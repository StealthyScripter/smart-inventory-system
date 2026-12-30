require "rails_helper"
RSpec.describe "Simplified merchant workspace", type: :request do
  let!(:owner) { create_authenticated_user(role: "supplier") }
  let!(:account) { Account.create_with_owner!(creator: owner, name: "Fictional UI store", account_type: "enterprise_merchant") }
  let!(:supplier) { Supplier.create!(name: "Fictional UI supplier") }
  let!(:profile) { MerchantProfile.create!(account: account, supplier: supplier, display_name: account.name) }
  let!(:category) { Category.create!(name: "Fictional UI category") }
  let!(:site) { Location.create!(account: account, name: "Fictional UI site") }
  let!(:product) { Product.create!(account: account, supplier: supplier, category: category, name: "Fictional public item", sku: "UI-PUBLIC", selling_price: 10, marketplace_status: "public") }
  let!(:local) { Product.create!(account: account, supplier: supplier, category: category, name: "Fictional local item", sku: "UI-LOCAL", listing_scope: "local") }
  before { login_as(owner) }
  def doc
    Nokogiri::HTML(response.body)
  end

  it "uses exactly seven approved primary entries and three authoritative dashboard metrics without double counting order lines" do
    buyer = create_authenticated_user(role: "customer")
    order = Order.create!(user: buyer, status: "pending", total_amount: 30)
    2.times { order.order_items.create!(account: account, supplier: supplier, product: product, quantity: 1, unit_price: 15, total_amount: 15) }
    SalesTransaction.create!(product: product, location: site, user: owner, quantity: 2, unit_price: 10, total_amount: 20, transaction_date: Time.current)
    get merchant_root_path
    expect(doc.css(".merchant-primary-nav a").map { |link| link.css("span").last.text }).to eq(%w[Dashboard MyStore Transactions Contacts Analytics Messages Profile])
    expect(doc.css(".merchant-kpis section").size).to eq(3)
    expect(doc.at_css('[data-metric="listings"] strong').text).to eq("1 / 2")
    expect(doc.at_css('[data-metric="pending"] strong').text).to eq("1")
    expect(doc.at_css('[data-metric="pending"]').text).to include("$30.00")
    expect(doc.at_css('[data-metric="today"] strong').text).to eq("1")
    expect(doc.at_css('[data-metric="today"]').text).to include("$20.00")
    expect(doc.css('a').map(&:text)).not_to include("Add product", "View orders", "Marketplace Listings")
    SalesTransaction.create!(product: product, location: site, user: owner, quantity: 1, transaction_date: Time.current)
    get merchant_root_path
    expect(doc.at_css('[data-metric="today"] strong').text).to eq("2")
    expect(doc.at_css('[data-metric="today"]').text).to include("Value unavailable")
  end

  it "shows all stock by default, applies real publication state filters and renders green indicators accurately" do
    [product, local].each { |entry| entry.stock_levels.find_or_create_by!(location: site).update!(account: account, current_quantity: 10) }
    get merchant_inventory_path
    expect(doc.css('tbody tr').map(&:text).join).to include(product.name, local.name)
    expect(doc.css('tbody .marketplace-dot').size).to eq(1)
    get merchant_inventory_path, params: { visibility: "published" }
    expect(doc.css('tbody').text).to include(product.name)
    expect(doc.css('tbody').text).not_to include(local.name)
    product.marketplace_listing.update!(visibility: "private")
    get merchant_inventory_path, params: { visibility: "local" }
    expect(doc.css('tbody').text).to include(product.name, local.name)
    expect(doc.css('tbody .marketplace-dot')).to be_empty
  end

  it "paginates product records and keeps publication and duplicate actions without nested forms or a Marketplace column" do
    25.times { |i| Product.create!(account: account, supplier: supplier, category: category, name: "Another #{i}", sku: "UI-#{i}") }
    get merchant_products_path
    expect(doc.css('tbody tr').size).to eq(25)
    expect(doc.css('th').map(&:text)).not_to include("Marketplace")
    expect(doc.css('form form')).to be_empty
    get merchant_products_path, params: { q: "Fictional public" }
    expect(doc.css('tbody tr').size).to eq(1)
    expect(doc.css('tbody').text).to include(product.name)
    expect(response.body).to include("Add product", "Duplicate", "Archive")
  end

  it "retains POS posting and exposes no completed-sale update or delete action" do
    product.stock_levels.find_or_create_by!(location: site).update!(account: account, current_quantity: 10)
    get merchant_sales_path
    expect(response.body).to include('data-controller="merchant-pos"', category.name)
    post merchant_sales_path, params: { product_id: product.id, location_id: site.id, quantity: 2, token: SecureRandom.uuid }
    sale = SalesTransaction.sole
    expect(sale.total_amount).to eq(20)
    expect(product.stock_levels.sole.current_quantity).to eq(8)
    get merchant_sales_path, params: { view: "completed" }
    expect(doc.css('tbody').text).to include(product.name, "$20.00")
    expect(doc.css('tbody button, tbody form')).to be_empty
    expect(doc.at_css('tbody a')["href"]).to eq(sale_path(sale))
  end

  it "keeps contact lookups scoped and denies employees direct contact access" do
    buyer = create_authenticated_user(role: "customer")
    other = create_authenticated_user(role: "customer")
    order = Order.create!(user: buyer, total_amount: 10)
    order.order_items.create!(account: account, supplier: supplier, product: product, quantity: 1, unit_price: 10, total_amount: 10)
    MerchantCustomer.create!(account: account, name: buyer.full_name, email: buyer.email, platform_user: buyer)
    get merchant_contacts_path, params: { kind: "customers" }
    expect(doc.css('tbody').text).to include(buyer.email)
    expect(doc.css('tbody').text).not_to include(other.email)
    account.add_member!(other, role: "employee")
    login_as(other)
    get merchant_contacts_path
    expect(response).to have_http_status(:forbidden)
  end

  it "redirects owners and managers to operations while preserving explicit customer sign-in" do
    post login_path, params: { email: owner.email, password: "password123" }
    expect(response).to redirect_to(merchant_root_path)
    manager = create_authenticated_user(role: "guest")
    account.add_member!(manager, role: "manager")
    post login_path, params: { email: manager.email, password: "password123" }
    expect(response).to redirect_to(merchant_root_path)
    customer = create_authenticated_user(role: "customer")
    post customers_sign_in_path, params: { email: customer.email, password: "password123" }
    expect(response).to redirect_to(catalog_path)
  end
end
