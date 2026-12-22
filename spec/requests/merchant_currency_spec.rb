require "rails_helper"

RSpec.describe "Merchant currency", type: :request do
  def register(code)
    post merchants_sign_up_path, params: {
      merchant: { account_type: "enterprise_merchant", shop_name: "Currency shop", currency: code },
      user: { first_name: "Test", last_name: "Owner", email: "currency@example.org",
        password: "password123", password_confirmation: "password123" }
    }
  end

  it "offers dollars and shillings and rejects unsupported currencies without creating a user" do
    get merchants_sign_up_path
    expect(response.body).to include("USD", "KES")
    expect { register("GBP") }.not_to change(User, :count)
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("currency")
  end

  it "uses the shop's KES amounts consistently and keeps different currencies separate" do
    register("KES")
    merchant = Account.merchants.sole
    expect(merchant.currency).to eq("KES")
    expect(merchant.update(currency: "USD")).to be(false)
    merchant.reload
    product = Product.create!(category: Category.create!(name: "Tools"), supplier: merchant.merchant_profile.supplier,
      account: merchant, name: "Hammer", sku: "KSH", marketplace_status: "public", selling_price: 1234.56, unit_cost: 400)
    get merchant_products_path
    expect(response.body).to include("KES 1,234.56")
    get catalog_product_path(product)
    expect(response.body).to include("KES 1,234.56")

    customer = create_authenticated_user(role: "customer")
    login_as(customer)
    post cart_path, params: { product_id: product.id, quantity: 2 }
    [cart_path, checkout_path].each do |path|
      get path
      expect(response.body).to include("KES 2,469.12")
    end
    post checkout_path
    order = customer.orders.sole
    expect(order.currency).to eq("KES")
    mismatch = Payment.new(order: order, provider: "manual", currency: "USD", amount: 1, status: "pending")
    expect(mismatch).not_to be_valid
    expect(mismatch.errors[:currency]).to include("must match the order")
    post payments_path, params: { order_id: order.id, currency: "USD" }
    expect(order.reload.payments.sole.currency).to eq("KES")
    get customer_order_path(order)
    expect(response.body).to include("KES 2,469.12")
    get customer_order_path(order, format: :pdf)
    expect(response.body).to include("KES 2,469.12")

    customer.orders.create!(status: "pending", total_amount: 10)
    get customer_analytics_path
    expect(response.body).to include("KES 2,469.12", "$10.00")
    get customer_analytics_path(format: :csv)
    expect(response.body).to include("purchase_total_KES,2469.12", "purchase_total_USD,10")
    login_as(create_authenticated_user(role: "admin"))
    get admin_analytics_path
    expect(response.body).to include("KES 2,469.12", "$10.00")
  end

  it "groups inventory values by currency without converting amounts" do
    register("KES")
    account = Account.merchants.sole
    category = Category.create!(name: "Materials")
    site = Location.create!(name: "Kiosk", account: account)
    office = Location.create!(name: "Office")
    kes = Product.create!(account: account, category: category, name: "Paper", sku: "KES", unit_cost: 50)
    usd = Product.create!(category: category, name: "Pen", sku: "USD", unit_cost: 7)
    kes.stock_levels.create!(location: site, current_quantity: 10)
    usd.stock_levels.create!(location: office, current_quantity: 2)
    login_as(create_authenticated_user(role: "admin"))
    [dashboard_path, inventory_path].each do |path|
      get path
      expect(response.body).to include("KES 500.00", "$14.00")
      expect(response.body).not_to include("$514.00")
    end
  end
end
