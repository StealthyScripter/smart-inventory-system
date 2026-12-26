require "rails_helper"

RSpec.describe "Basic shop workflow", type: :request do
  let(:shop) { Account.find_by!(name: "Spares") }
  let(:site) { Location.find_by!(account: shop) }
  let(:product) { Product.find_by!(name: "Bolt") }
  let(:sale) { { product_id: product.id, location_id: site.id, quantity: 2, token: SecureRandom.uuid } }

  before do
    post merchants_sign_up_path, params: {
      user: { first_name: "Sam", last_name: "Doe", email: "sam@example.org",
              password: "Password123!", password_confirmation: "Password123!" },
      merchant: { shop_name: "Spares", currency: "KES", account_type: "enterprise_merchant" }
    }
    post merchant_products_path, params: { product: { name: "Bolt", selling_price: "4.25",
      supplier_id: shop.merchant_profile.supplier_id, category_id: Category.first!.id } }
    post merchant_inventory_entries_path, params: sale.merge(kind: "receipt", quantity: 5, token: SecureRandom.uuid)
  end

  it "records one sale at the saved price, preserving stock history and rejecting overselling" do
    2.times { post "/merchant/sales", params: sale.merge(unit_price: 1) }
    expect(SalesTransaction.sole.total_amount).to eq(8.50)
    post "/merchant/sales", params: sale.merge(quantity: 4, token: SecureRandom.uuid)
    expect(flash[:alert]).to be_present
    expect(product.stock_levels.sole.current_quantity).to eq(3)
    expect(product.stock_movements.sale.sole.signed_quantity).to eq(-2)
    get "/merchant/sales", params: { view: "completed" }
    expect(response.body).to include("Bolt", "KES", "8.50")
    expect(product.destroy).to be_falsey
  end

  it "rejects a foreign site and a viewer" do
    post "/merchant/sales", params: sale.merge(location_id: Location.create!(name: "Outside").id)
    expect(response).to have_http_status(:not_found)
    viewer = create_authenticated_user(role: "customer")
    shop.add_member!(viewer, role: "viewer")
    login_as(viewer)
    post "/merchant/sales", params: sale
    expect(response).to have_http_status(:forbidden)
    expect(SalesTransaction.count).to eq(0)
    expect(product.stock_levels.sole.current_quantity).to eq(5)
  end

  it "protects receipts and prevents replay after restocking" do
    expect(product.destroy).to be_falsey
    level = product.reload.stock_levels.sole
    data = { stock_level: { current_quantity: 4, expected_quantity: 5, reason: "Count", token: SecureRandom.uuid } }
    patch merchant_inventory_item_path(level), params: data
    post merchant_inventory_entries_path, params: sale.merge(kind: "receipt", quantity: 1)
    patch merchant_inventory_item_path(level), params: data
    expect(level.reload.current_quantity).to eq(5)
    expect(product.stock_movements.adjustment.count).to eq(1)
  end
end
