require "rails_helper"
RSpec.describe "Multi-product merchant sales", type: :request do
  let!(:user) { create_authenticated_user(role: "supplier") }
  let!(:account) { Account.create_with_owner!(creator: user, name: "Sale workspace", account_type: "enterprise_merchant") }
  let!(:profile) { MerchantProfile.create!(account: account, supplier: Supplier.create!(name: "POS merchant"), display_name: account.name) }
  let!(:site) { Location.create!(account: account, name: "Sale site") }
  let!(:products) { 2.times.map { |i| Product.create!(account: account, category: Category.find_or_create_by!(name: "Sale category"), name: "Sale item #{i}", sku: "SALE-#{i}", selling_price: 5) } }
  before do
    products.each { |product| StockPosting.new(product: product, actor: user).entry!(location: site, kind: "receipt", quantity: 4, token: SecureRandom.uuid, reason: "Fixture") }
    login_as(user)
  end
  it "submits all lines once, shows one receipt and counts one dashboard transaction" do
    data = { location_id: site.id, token: SecureRandom.uuid, items: products.map { |p| { product_id: p.id, quantity: 1 } } }
    2.times { post merchant_sales_path, params: data }
    sale = StoreSale.sole
    expect(response).to redirect_to(merchant_sale_path(sale))
    get merchant_sale_path(sale)
    products.each { |product| expect(response.body).to include(product.name) }
    expect(response.body).to include(sale.reference)
    get merchant_sales_path(view: "completed")
    expect(response.body.scan(sale.reference).size).to eq(1)
    get merchant_root_path
    expect(response.body).to include("1", "10.00")
    patch merchant_sale_path(sale), params: { total_amount: 0 }
    expect(response).to have_http_status(:not_found)
  end
  it "keeps search collapsed and rejects foreign records and employee sales" do
    get merchant_sales_path
    expect(response.body).to include('class="merchant-pos-search"')
    expect(response.body).not_to include('<details open')
    other = Account.create!(name: "Other sale business", account_type: "enterprise_merchant")
    foreign = Product.create!(account: other, category: products.first.category, name: "Foreign", sku: "FOREIGN-SALE", selling_price: 1)
    post merchant_sales_path, params: { location_id: site.id, token: SecureRandom.uuid, items: [{ product_id: foreign.id, quantity: 1 }] }
    expect(StoreSale.count).to eq(0)
    post merchant_sales_path, params: { location_id: site.id, token: SecureRandom.uuid, items: { product_id: products.first.id, quantity: 1 } }
    expect(response).to have_http_status(:see_other)
    expect(StoreSale.count).to eq(0)
    employee = create_authenticated_user(role: "guest")
    account.add_member!(employee, role: "employee")
    login_as(employee)
    post merchant_sales_path, params: { location_id: site.id, token: SecureRandom.uuid, items: [{ product_id: products.first.id, quantity: 1 }] }
    expect(response).to have_http_status(:forbidden)
    expect(StoreSale.count).to eq(0)
  end
end
