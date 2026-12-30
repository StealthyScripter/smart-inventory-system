require "rails_helper"

RSpec.describe "Inventory restoration", type: :request do
  let(:customer) { create_authenticated_user(role: "customer") }
  let!(:supplier) { Supplier.create!(name: "Restored Store", shop_status: "public") }
  let!(:category) { Category.create!(name: "Restored Category") }
  let!(:product) { Product.create!(supplier: supplier, category: category, name: "Restored Goods", sku: "RESTORE-1", selling_price: 12, marketplace_status: "public") }

  it "uses the real public marketplace for the Inventory product root" do
    previous = ENV["APP_PRODUCT"]
    begin
      ENV["APP_PRODUCT"] = "inventory"
      Rails.application.reload_routes!
      get root_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Restored Goods", "Marketplace", "Search marketplace")
    ensure
      ENV["APP_PRODUCT"] = previous
      Rails.application.reload_routes!
    end
  end

  it "keeps an inventory-context customer sign-in in the shopping experience" do
    post "/inventory/sign_in", params: { email: customer.email, password: "password123" }
    expect(response).to redirect_to(catalog_path)
  end

  it "does not expose a private empty merchant storefront" do
    private_store = Supplier.create!(name: "Private Clinic Supplier", contact_email: "internal@example.org")
    get merchant_storefront_path(private_store)
    expect(response).to have_http_status(:not_found)
    expect(response.body).not_to include("internal@example.org")
  end

  it "does not consider local-only products public through a boolean helper" do
    product.update!(listing_scope: "local")
    expect(product).not_to be_publicly_listed
  end

  it "rejects checkout quantities beyond known available inventory without changing deduction timing" do
    location = Location.create!(name: "Restoration warehouse")
    product.stock_levels.find_or_create_by!(location: location).update!(current_quantity: 2, reserved_quantity: 1)
    login_as(customer)
    post cart_path, params: { product_id: product.id, quantity: 2 }
    expect { post checkout_path }.not_to change(Order, :count)
    expect(product.stock_levels.sole.current_quantity).to eq(2)
  end
  it "keeps a multi-role customer shopping until an explicit authorized workspace switch" do
    account = Account.create_with_owner!(creator: customer, name: "Customer's business", account_type: "enterprise_merchant")
    MerchantProfile.create!(account: account, supplier: supplier, display_name: "Customer's business")
    post customers_sign_in_path, params: { email: customer.email, password: "password123" }
    get catalog_path
    expect(Nokogiri::HTML(response.body).css(".pubnav a").map(&:text)).to include("Marketplace", "Categories", "Stores")
    expect(response.body).not_to include('account-bottom-nav__label">Dashboard')
    patch workspace_path, params: { workspace: "operations" }
    expect(response).to redirect_to(merchant_root_path)
    follow_redirect!
    expect(response.body).to include("Owner / Manager", "Transactions")
    patch workspace_path, params: { workspace: "shopping" }
    expect(response).to redirect_to(catalog_path)
    expect(account.account_memberships.find_by!(user: customer).role).to eq("owner")
  end

  it "does not allow a customer-only user to select business operations" do
    login_as(customer)
    patch workspace_path, params: { workspace: "operations" }
    expect(response).to have_http_status(:forbidden)
    get workspace_path
    expect(response.body).not_to include("Business operations")
  end

  it "rejects malformed and fractional cart quantities rather than substituting a quantity" do
    login_as(customer)
    ["bad", "1.5", "0", "-2", "999999999999999999999"].each do |quantity|
      expect { post cart_path, params: { product_id: product.id, quantity: quantity } }.not_to change(CartItem, :count)
    end
  end

  it "retains read-only employee work, operational manager work and owner team administration" do
    account = Account.create_with_owner!(creator: customer, name: "Role-specific store", account_type: "enterprise_merchant")
    MerchantProfile.create!(account: account, supplier: supplier, display_name: "Role-specific store")
    login_as(customer)
    membership = account.account_memberships.find_by!(user: customer)
    membership.update!(role: "employee")
    get merchant_root_path
    expect(response).to redirect_to(merchant_sales_path)
    follow_redirect!
    expect(response.body).to include("Point of sale", "Inventory", "Transactions")
    expect(response.body).not_to include("Store orders", "Expenses", ">Team<", ">Analytics<")
    expect do
      post merchant_inventory_entries_path, params: { kind: "receipt", product_id: product.id, quantity: 3 }
    end.not_to change(StockMovement, :count)
    expect(response).to have_http_status(:forbidden)
    get merchant_analytics_path(format: :csv)
    expect(response).to have_http_status(:forbidden)
    membership.update!(role: "manager")
    get merchant_root_path
    expect(response.body).to include("Manager", "Transactions")
    get merchant_members_path
    expect(response).to have_http_status(:forbidden)
    membership.update!(role: "owner")
    get merchant_root_path
    expect(response.body).to include("Owner / Manager", "Transactions")
    get merchant_profile_path
    expect(response.body).to include(">Team<")
    get merchant_members_path
    expect(response).to have_http_status(:ok)
  end

  it "protects personal account updates and requires the current password to change email" do
    login_as(customer)
    patch customer_profile_path, params: { user: { first_name: "Updated", role: "admin" } }
    expect(customer.reload.first_name).to eq("Updated")
    expect(customer.role).to eq("customer")
    original = customer.email
    patch customer_profile_path, params: { user: { email: "changed@example.org" } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(customer.reload.email).to eq(original)
    patch customer_profile_path, params: { current_password: "password123", user: { email: "changed@example.org" } }
    expect(response).to have_http_status(:see_other)
    expect(customer.reload.email).to eq("changed@example.org")
  end

  it "does not expose Patient or Property records in an Inventory deployment" do
    previous = ENV["APP_PRODUCT"]
    begin
      ENV["APP_PRODUCT"] = "inventory"
      account = Account.create_with_owner!(creator: customer, name: "Inventory-only organization", account_type: "enterprise_merchant")
      MerchantProfile.create!(account: account, supplier: supplier, display_name: "Inventory-only organization")
      login_as(customer)
      [patient_patients_path, patient_root_path, patient_observations_path, property_properties_path, property_tenants_path].each do |path|
        get path
        expect(response).to have_http_status(:not_found)
      end
      expect { post patient_patients_path, params: { patient: { name: "Denied" } } }.not_to change(Patient, :count)
      expect(response).to have_http_status(:not_found)
      expect { post property_properties_path, params: { property: { name: "Denied" } } }.not_to change(Property, :count)
      expect(response).to have_http_status(:not_found)
    ensure
      ENV["APP_PRODUCT"] = previous
    end
  end
  it "keeps customer registration linked from customer sign-in in an Inventory deployment" do
    previous = ENV["APP_PRODUCT"]
    begin
      ENV["APP_PRODUCT"] = "inventory"
      get customers_sign_in_path
      expect(response.body).to include("href=\"#{customers_sign_up_path}\"")
      expect(response.body).not_to include('href="/inventory/sign_up"')
    ensure
      ENV["APP_PRODUCT"] = previous
    end
  end

  it "withdraws paused or suspended merchants from public product and storefront discovery" do
    supplier.update!(shop_status: "paused")
    get catalog_path
    expect(response.body).not_to include(product.name)
    expect(SearchService.new.products).not_to include(product)
    expect(product).not_to be_publicly_listed
    get merchant_storefront_path(supplier)
    expect(response).to have_http_status(:not_found)
    supplier.update!(shop_status: "public")
    account = Account.create_with_owner!(creator: customer, name: "Suspended seller", account_type: "enterprise_merchant")
    MerchantProfile.create!(account: account, supplier: supplier, display_name: "Suspended seller")
    account.update!(status: "suspended")
    expect(supplier.reload).not_to be_public_shop
    get catalog_path
    expect(response.body).not_to include(product.name)
    get merchant_storefront_path(supplier)
    expect(response).to have_http_status(:not_found)
  end
end
