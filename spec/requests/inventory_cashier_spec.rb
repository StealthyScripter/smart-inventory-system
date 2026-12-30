require "rails_helper"
RSpec.describe "Approved Inventory access profiles", type: :request do
  let!(:owner) { create_authenticated_user(role: "supplier") }
  let!(:account) { Account.create_with_owner!(creator: owner, name: "Terminal business", account_type: "enterprise_merchant", currency: "KES") }
  let!(:supplier) { Supplier.create!(name: "Terminal shop", shop_status: "public") }
  let!(:profile) { MerchantProfile.create!(account: account, supplier: supplier, display_name: account.name) }
  let!(:site) { Location.create!(account: account, name: "Terminal register") }
  let!(:product) { Product.create!(account: account, supplier: supplier, category: Category.create!(name: "Terminal category"), name: "Terminal product", sku: "TERMINAL-1", selling_price: 10, unit_cost: 3, marketplace_status: "public", listing_scope: "both") }
  let!(:cashier) { create_authenticated_user(role: "guest", email: "terminal-cashier@example.test") }
  before do
    account.add_member!(cashier, role: "cashier")
    StockPosting.new(product: product, actor: owner).entry!(location: site, kind: "receipt", quantity: 10, token: SecureRandom.uuid, reason: "Fixture")
    login_as(cashier)
  end
  def start_till(actor = cashier)
    InventoryTill.open!(account: account, actor: actor, location: site, opening_float: "100", token: SecureRandom.uuid)
  end
  it "lands at the dedicated POS without the business sidebar, private costs or customer directory" do
    get merchant_root_path
    expect(response).to redirect_to(merchant_sales_path)
    follow_redirect!
    expect(response).to have_http_status(:ok)
    doc = Nokogiri::HTML(response.body)
    expect(doc.css(".sidebar,.side-nav")).to be_empty
    expect(doc.css(".pos-top").text).to include("Sign out", cashier.full_name)
    expect(response.body).not_to include("Unit cost", "Purchase cost", "Profit", 'name="merchant_customer_id"')
  end
  it "denies prohibited pages and forged writes, including generic back-office routes" do
    before = [product.stock_levels.sole.current_quantity, Product.count, StockMovement.count, AccountMembership.count]
    [merchant_products_path, new_merchant_product_path, edit_merchant_product_path(product), merchant_inventory_path,
      merchant_analytics_path, merchant_contacts_path, merchant_expenses_path, merchant_purchase_orders_path,
      merchant_members_path, edit_merchant_account_settings_path, merchant_orders_path, locations_path, product_path(product), merchant_profile_path].each do |path|
      get path
      expect(response).to have_http_status(:forbidden), path
    end
    post merchant_products_path, params: { product: { name: "Forged" } }
    expect(response).to have_http_status(:forbidden)
    patch product_path(product), params: { product: { selling_price: 1 } }
    expect(response).to have_http_status(:forbidden)
    delete product_path(product)
    expect(response).to have_http_status(:forbidden)
    post merchant_inventory_entries_path, params: { product_id: product.id, location_id: site.id, quantity: 50, kind: "receipt" }
    expect(response).to have_http_status(:forbidden)
    expect([product.stock_levels.sole.current_quantity, Product.count, StockMovement.count, AccountMembership.count]).to eq(before)
  end
  it "records only a complete attributed POS payment and cannot retrieve another cashier's receipt or till" do
    till = start_till
    data = { location_id: site.id, token: SecureRandom.uuid, items: [{ product_id: product.id, quantity: 2 }], payment: { session_id: till.id, payment_method: "cash", tendered: "50" } }
    2.times { post merchant_sales_path, params: data }
    receipt = StoreSale.sole
    expect(response).to redirect_to(merchant_sale_path(receipt))
    expect(InventorySalePayment.sole.change_given).to eq(30)
    expect(product.stock_levels.sole.current_quantity).to eq(8)
    get merchant_sale_path(receipt)
    expect(response.body).to include("Cash", "50.00", "30.00")
    owner_site = Location.create!(account: account, name: "Owner register")
    owner_till = InventoryTill.open!(account: account, actor: owner, location: owner_site, opening_float: "0", token: SecureRandom.uuid)
    foreign = StoreSalePosting.call(account: account, actor: owner, location: site, token: SecureRandom.uuid, items: [{ product_id: product.id, quantity: 1 }])
    get merchant_sale_path(foreign)
    expect(response).to have_http_status(:not_found)
    get merchant_till_path(owner_till)
    expect(response).to have_http_status(:not_found)
    data[:token] = SecureRandom.uuid
    data[:payment][:session_id] = owner_till.id
    expect { post merchant_sales_path, params: data }.not_to change(StoreSale, :count)
    expect(response).to have_http_status(:not_found)
  end
  it "permits Employee POS and read-only stock while preserving management denials" do
    account.account_memberships.find_by!(user: cashier).update!(role: "employee")
    get merchant_sales_path
    expect(response).to have_http_status(:ok)
    foreign_account = Account.create!(name: "Foreign stock organization", account_type: "enterprise_merchant")
    foreign_site = Location.create!(account: foreign_account, name: "Foreign private warehouse")
    product.stock_levels.create!(account: foreign_account, location: foreign_site, current_quantity: 999)
    get merchant_inventory_path
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("Foreign private warehouse", ">999<")
    expect(response.body).not_to include("Movement history", "Edit product")
    [merchant_analytics_path, merchant_members_path, merchant_contacts_path, merchant_expenses_path, merchant_purchase_orders_path].each do |path|
      get path
      expect(response).to have_http_status(:forbidden)
    end
    till = start_till
    post merchant_sales_path, params: { location_id: site.id, token: SecureRandom.uuid, items: [{ product_id: product.id, quantity: 1 }], payment: { session_id: till.id, payment_method: "card", tendered: "10" } }
    expect(response).to have_http_status(:see_other)
    expect(InventorySalePayment.sole.payment_method).to eq("card")
  end
  it "preserves manager ownership limits and specialist grants while removing specialist assignment options" do
    login_as(owner)
    specialist = create_authenticated_user(role: "guest", email: "legacy-catalog@example.test")
    legacy = account.add_member!(specialist, role: "catalog_manager")
    get merchant_members_path
    expect(response).to have_http_status(:ok)
    expect(legacy.reload.permissions).to eq(%i[manage_catalog publish_listings archive_listings])
    manager = create_authenticated_user(role: "guest", email: "terminal-manager@example.test")
    account.add_member!(manager, role: "manager")
    login_as(manager)
    get merchant_analytics_path
    expect(response).to have_http_status(:ok)
    patch merchant_member_path(legacy), params: { account_membership: { role: "owner" } }
    expect(response).to have_http_status(:forbidden)
    expect(legacy.reload.role).to eq("catalog_manager")
  end
  it "rejects malformed register identifiers without posting a partial sale" do
    till = start_till
    payload = { location_id: site.id, token: SecureRandom.uuid, items: [{ product_id: product.id, quantity: 1 }], payment: { session_id: [till.id], payment_method: "cash", tendered: "10" } }
    expect { post merchant_sales_path, params: payload }.not_to change(StoreSale, :count)
    expect(response).to have_http_status(:see_other)
    payload[:location_id] = [site.id]
    payload[:payment][:session_id] = till.id
    expect { post merchant_sales_path, params: payload }.not_to change(StoreSale, :count)
    expect(response).to have_http_status(:see_other)
  end

  it "does not use platform privileges to bypass an ambiguous cashier business selection" do
    cashier.update!(role: "admin")
    other = Account.create!(name: "Second terminal business", account_type: "enterprise_merchant")
    MerchantProfile.create!(account: other, supplier: Supplier.create!(name: "Second terminal supplier"), display_name: other.name)
    other.add_member!(cashier, role: "cashier")
    login_as(cashier)
    get merchant_accounts_path
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("sidebar--admin", "side-nav")
    get products_path
    expect(response).to have_http_status(:forbidden)
    patch merchant_accounts_path, params: { account_id: account.id }
    expect(response).to have_http_status(:see_other)
    get products_path
    expect(response).to have_http_status(:forbidden)
  end
  it "keeps an independently authorized Customer identity separate from Employee business access" do
    cashier.update!(role: "customer")
    account.account_memberships.find_by!(user: cashier).update!(role: "employee")
    post inventory_sign_in_path, params: { email: cashier.email, password: "password123", login_context: "inventory" }
    expect(response).to redirect_to(merchant_sales_path)
    post customers_sign_in_path, params: { email: cashier.email, password: "password123", login_context: "customer" }
    expect(response).to redirect_to(catalog_path)
    get customer_profile_path
    expect(response).to have_http_status(:ok)
    get merchant_analytics_path
    expect(response).to have_http_status(:forbidden)
    private_notice = Notification.create!(user: cashier, account: account, event_type: "expense.recorded", title: "Private financial notice")
    personal = Notification.create!(user: cashier, event_type: "order.fulfillment", title: "Personal order notice")
    get notifications_path
    expect(response.body).to include(personal.title)
    expect(response.body).not_to include(private_notice.title)
    patch notification_path(private_notice)
    expect(response).to have_http_status(:not_found)
    expect(private_notice.reload.read_at).to be_nil
  end

  it "defaults customer-backed owners to business while retaining explicit customer sign-in" do
    owner.update!(role: "customer")
    post inventory_sign_in_path, params: { email: owner.email, password: "password123", login_context: "inventory" }
    expect(response).to redirect_to(merchant_root_path)
    post customers_sign_in_path, params: { email: owner.email, password: "password123", login_context: "customer" }
    expect(response).to redirect_to(catalog_path)
    expect(account.account_memberships.find_by!(user: owner).role).to eq("owner")
  end
  it "renders Help for guests and authorized operational users without exposing management actions" do
    delete logout_path
    get inventory_help_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Help and FAQ", "How do I recover access?")
    expect(response.body).not_to include("How do I count my till?")
    helper_employee = create_authenticated_user(role: "guest", email: "help-employee@example.test")
    account.add_member!(helper_employee, role: "employee")
    login_as(helper_employee)
    get inventory_help_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("How do I count my till?")
    expect(response.body).not_to include(merchant_members_path)
  end
end
