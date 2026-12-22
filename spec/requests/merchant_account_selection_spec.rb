require "rails_helper"

RSpec.describe "Merchant account selection", type: :request do
  let(:operator) { create_authenticated_user(role: "supplier") }
  let(:category) { Category.create!(name: "Supplies") }

  def shop(name, role: "owner")
    account = Account.create!(name: name, account_type: "enterprise_merchant")
    supplier = Supplier.create!(name: name, default_lead_time_days: 1)
    MerchantProfile.create!(account: account, supplier: supplier, display_name: name)
    SupplierUser.create!(supplier: supplier, user: operator)
    account.add_member!(operator, role: role)
    product = Product.create!(category: category, supplier: supplier, account: account, name: "#{name} item", sku: name)
    [account, product]
  end

  it "requires a choice for multiple accounts and limits product access to the selected shop" do
    first, a = shop("Alpha")
    second, b = shop("Beta")
    post merchants_sign_in_path, params: { email: operator.email, password: "password123" }
    expect(response).to redirect_to("/merchant/accounts")
    get "/merchant/accounts"
    expect(response.body).to include("Alpha", "Beta")
    get merchant_products_path
    expect(response).to redirect_to("/merchant/accounts")

    patch "/merchant/accounts", params: { account_id: first.id }
    expect(response).to redirect_to(merchant_root_path)
    get merchant_root_path
    expect(response.body).to include("Switch shop")
    get merchant_products_path
    expect(response.body).to include(a.name)
    expect(response.body).not_to include(b.name)
    get barcode_product_path(b)
    expect(response).to have_http_status(:forbidden)

    patch "/merchant/accounts", params: { account_id: second.id }
    get merchant_products_path
    expect(response.body).to include(b.name)
    expect(response.body).not_to include(a.name)
    get products_path
    expect(response.body).not_to include(a.name)
  end

  it "denies stale requests without falling through to a legacy supplier link" do
    account, product = shop("Alpha")
    login_as(operator)
    get merchant_root_path
    expect(response).to have_http_status(:ok)
    account.account_memberships.first.update!(active: false)

    patch merchant_inventory_product_marketplace_path(product), params: { visibility_choice: "marketplace" }
    expect(response).to have_http_status(:forbidden)
    expect(product.reload.marketplace_status).to eq("draft")
    get merchant_root_path
    expect(response).to have_http_status(:forbidden)
    patch "/merchant/accounts", params: { account_id: account.id }
    expect(response).to have_http_status(:forbidden)
  end

  it "rejects suspended and unrelated accounts and does not switch silently" do
    first, = shop("Alpha")
    second, = shop("Beta")
    unrelated = Account.create!(name: "Other", account_type: "enterprise_merchant")
    login_as(operator)
    patch "/merchant/accounts", params: { account_id: first.id }
    patch "/merchant/accounts", params: { account_id: unrelated.id }
    expect(response).to have_http_status(:forbidden)
    get merchant_root_path
    expect(response.body).to include("Today at Alpha")
    first.update!(status: "suspended")
    get merchant_root_path
    expect(response).to redirect_to("/merchant/accounts")
    patch "/merchant/accounts", params: { account_id: first.id }
    expect(response).to have_http_status(:forbidden)
    patch "/merchant/accounts", params: { account_id: second.id }
    get merchant_root_path
    expect(response.body).to include("Today at Beta")
  end

  it "keeps viewer permissions on the back-office product routes" do
    _, product = shop("Alpha", role: "viewer")
    login_as(operator)
    patch product_path(product), params: { product: { name: "Changed" } }
    expect(product.reload.name).to eq("Alpha item")
  end
end
