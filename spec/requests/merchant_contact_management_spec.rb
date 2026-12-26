require "rails_helper"
RSpec.describe "Merchant contact management", type: :request do
  let!(:owner) { create_authenticated_user(role: "supplier") }
  let!(:account) { Account.create_with_owner!(creator: owner, name: "Fictional contact business", account_type: "enterprise_merchant") }
  let!(:shop) { Supplier.create!(name: "Fictional shop") }
  let!(:profile) { MerchantProfile.create!(account: account, supplier: shop, display_name: account.name) }
  let!(:product) { Product.create!(account: account, supplier: shop, category: Category.create!(name: "Contact fixtures"), name: "Contact item", sku: "CONTACT-ITEM") }
  before { login_as(owner) }
  it "reuses private supplier records and links supplied products without changing catalog ownership" do
    post merchant_contacts_path(kind: "suppliers"), params: { contact: { name: "Fictional vendor", email: "vendor@example.org", contact_person: "Fictional buyer", product_ids: [product.id], owner_account_id: -1 } }
    vendor = Supplier.find_by!(name: "Fictional vendor")
    expect(vendor.owner_account).to eq(account)
    expect(vendor.supplied_products).to eq([product])
    expect(product.reload.supplier).to eq(shop)
    expect(Supplier.open_for_public_sales).not_to include(vendor)
    AccountBackfill.call
    expect(vendor.reload.merchant_profile).to be_nil
    patch archive_merchant_contact_path(vendor, kind: "suppliers")
    expect(vendor.reload.contact_archived_at).to be_present
    expect(vendor.supplied_products).to eq([product])
    get merchant_contacts_path(kind: "suppliers", status: "archived")
    expect(response.body).to include(vendor.name)
  end
  it "does not pause an existing storefront when archiving its procurement contact" do
    shop.update!(shop_status: "public")
    patch archive_merchant_contact_path(shop, kind: "suppliers")
    expect(shop.reload.shop_status).to eq("public")
    expect(shop.discarded_at).to be_nil
  end
  it "keeps customer contacts independent from linked platform accounts" do
    buyer = create_authenticated_user(role: "customer")
    order = Order.create!(user: buyer, total_amount: 10)
    order.order_items.create!(supplier: shop, product: product, quantity: 1, unit_price: 10, total_amount: 10)
    post merchant_contacts_path(kind: "customers"), params: { contact: { name: "Fictional local contact", email: "local@example.org", platform_user_id: buyer.id } }
    contact = MerchantCustomer.sole
    patch merchant_contact_path(contact, kind: "customers"), params: { contact: { name: "Updated local contact", lock_version: contact.lock_version } }
    expect(contact.reload.name).to eq("Updated local contact")
    expect(buyer.reload.full_name).not_to eq(contact.name)
    get merchant_contact_path(contact, kind: "customers")
    expect(response.body).to include(order.order_number)
    patch archive_merchant_contact_path(contact, kind: "customers")
    expect(contact.reload.archived_at).to be_present
    expect(Order.exists?(order.id)).to be(true)
  end
  it "rejects another business's supplier/product/customer identities" do
    foreign = Account.create!(name: "Foreign contact business", account_type: "enterprise_merchant")
    vendor = Supplier.create!(owner_account: foreign, name: "Foreign vendor")
    customer = MerchantCustomer.create!(account: foreign, name: "Foreign customer")
    [merchant_contact_path(vendor, kind: "suppliers"), merchant_contact_path(customer, kind: "customers")].each do |path|
      get path
      expect(response).to have_http_status(:not_found)
    end
    unrelated = Product.create!(account: foreign, category: product.category, name: "Foreign item", sku: "FOREIGN-CONTACT")
    expect do
      post merchant_contacts_path(kind: "suppliers"), params: { contact: { name: "Invalid vendor", product_ids: [unrelated.id] } }
    end.not_to change(Supplier, :count)
    expect(response).to have_http_status(:not_found)
  end
  it "preserves concurrent edits and rejects employee writes" do
    contact = MerchantCustomer.create!(account: account, name: "Fictional contact")
    contact.update!(phone: "5550101")
    patch merchant_contact_path(contact, kind: "customers"), params: { contact: { name: "Stale", lock_version: 0 } }
    expect(response).to have_http_status(:conflict)
    expect(contact.reload.name).to eq("Fictional contact")
    employee = create_authenticated_user(role: "guest")
    account.add_member!(employee, role: "employee")
    login_as(employee)
    expect do
      post merchant_contacts_path(kind: "customers"), params: { contact: { name: "Forbidden" } }
    end.not_to change(MerchantCustomer, :count)
    expect(response).to have_http_status(:forbidden)
  end
end
