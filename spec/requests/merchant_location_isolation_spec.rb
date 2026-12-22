require "rails_helper"

RSpec.describe "Merchant locations", type: :request do
  let(:owner) { create_authenticated_user(role: "customer") }
  let(:account) { Account.create_with_owner!(creator: owner, name: "Local", account_type: "enterprise_merchant") }
  let(:other) { Account.create!(name: "Foreign", account_type: "enterprise_merchant") }
  let(:supplier) { Supplier.create!(name: "Local shop", default_lead_time_days: 1) }
  let(:category) { Category.create!(name: "Tools") }
  let!(:local) { Location.create!(name: "My store", account: account) }
  let!(:foreign) { Location.create!(name: "Their store", account: other) }

  before do
    MerchantProfile.create!(account: account, supplier: supplier, display_name: "Local")
    login_as(owner)
  end

  it "isolates merchant location reads and writes and denies platform dashboards" do
    get locations_path
    expect(response.body).to include(local.name)
    expect(response.body).not_to include(foreign.name)
    patch location_path(foreign), params: { location: { name: "Edited" } }
    expect(response).to have_http_status(:not_found)
    expect(foreign.reload.name).to eq("Their store")
    get dashboard_path
    expect(response).to have_http_status(:forbidden)
  end

  it "initializes a new site only with this shop's products" do
    product = Product.create!(name: "Hammer", sku: "OWN", category: category, supplier: supplier, account: account)
    Product.create!(name: "Saw", sku: "OTHER", category: category, account: other)
    post locations_path, params: { location: { name: "Annex", account_id: other.id } }
    site = Location.find_by!(name: "Annex")
    expect(site.account).to eq(account)
    expect(site.stock_levels.pluck(:product_id, :account_id)).to eq([[product.id, account.id]])
  end

  it "scopes initial product stock to owned sites" do
    post merchant_products_path, params: {
      product: { name: "Axe", sku: "LOCAL", category_id: category.id, supplier_id: supplier.id }
    }
    expect(Product.find_by!(sku: "LOCAL").stock_levels.pluck(:location_id)).to eq([local.id])
  end

  it "rejects a manager from outside the account" do
    outsider = create_authenticated_user(role: "regional_manager")
    patch location_path(local), params: { location: { manager_id: outsider.id } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(local.reload.manager_id).to be_nil
  end
end
