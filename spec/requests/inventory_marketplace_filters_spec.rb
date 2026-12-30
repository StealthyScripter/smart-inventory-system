require "rails_helper"
RSpec.describe "Approved public Inventory filters", type: :request do
  let!(:owner) { create_authenticated_user(role: "supplier") }
  let!(:account) { Account.create_with_owner!(creator: owner, name: "Filter business", account_type: "enterprise_merchant") }
  let!(:supplier) { Supplier.create!(name: "Filter store", shop_status: "public") }
  let!(:profile) { MerchantProfile.create!(account: account, supplier: supplier, display_name: account.name) }
  let!(:category) { Category.create!(name: "Filter category") }
  let!(:site) { Location.create!(account: account, name: "Filter site") }
  def product(name, price, public: true)
    Product.create!(account: account, supplier: supplier, category: category, name: name, sku: name.parameterize, selling_price: price, marketplace_status: public ? "public" : "private", listing_scope: "both")
  end
  it "combines publication, category, store, price and authoritative availability on the server" do
    available = product("Available filter product", 20)
    held = product("Held filter product", 25)
    private_product = product("Private filter product", 21, public: false)
    available.stock_levels.create!(account: account, location: site, current_quantity: 3, reserved_quantity: 0)
    held.stock_levels.create!(account: account, location: site, current_quantity: 3, reserved_quantity: 3)
    get catalog_path, params: { category_id: category.id, supplier_id: supplier.id, min_price: "19", max_price: "25", availability: "in_stock", sort: "price_desc" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(available.name)
    expect(response.body).not_to include(held.name, private_product.name)
    expect(response.body).to include("Clear filters")
    get catalog_path, params: { min_price: "not-a-number" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("No matching products")
  end
  it "exposes categories and stores without publishing private contacts" do
    product("Published filter product", 20)
    private_contact = Supplier.create!(owner_account: account, name: "Private procurement person", contact_email: "private@example.test")
    get inventory_categories_path
    expect(response.body).to include(category.name)
    get inventory_stores_path
    expect(response.body).to include(supplier.name)
    expect(response.body).not_to include(private_contact.name, private_contact.contact_email)
  end
end
