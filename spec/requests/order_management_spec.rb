require "rails_helper"

RSpec.describe "Order management", type: :request do
  let!(:category) { Category.create!(name: "Order Hardware") }
  let!(:supplier) { Supplier.create!(name: "Order Merchant", default_lead_time_days: 7) }
  let!(:other_supplier) { Supplier.create!(name: "Other Order Merchant", default_lead_time_days: 7) }
  let!(:merchant_user) { create_authenticated_user(role: "supplier", email: "orders.merchant@example.com") }
  let!(:merchant_link) { SupplierUser.create!(supplier: supplier, user: merchant_user) }
  let!(:customer) { create_authenticated_user(role: "customer", email: "orders.customer@example.com") }
  let!(:other_customer) { create_authenticated_user(role: "customer", email: "other.orders.customer@example.com") }
  let!(:location) { Location.create!(name: "Order Warehouse") }
  let!(:product) do
    Product.create!(name: "Order Bolt", sku: "ORDER-BOLT", category: category, supplier: supplier, marketplace_status: "public")
  end
  let!(:other_product) do
    Product.create!(name: "Other Bolt", sku: "OTHER-ORDER-BOLT", category: category, supplier: other_supplier, marketplace_status: "public")
  end
  let!(:order) do
    Order.create!(user: customer, status: "confirmed", total_amount: 10.00).tap do |record|
      record.order_items.create!(product: product, supplier: supplier, quantity: 2, unit_price: 5.00, total_amount: 10.00)
    end
  end

  before do
    StockLevel.find_or_create_by!(product: product, location: location).update!(current_quantity: 10, reserved_quantity: 0)
    StockLevel.find_or_create_by!(product: other_product, location: location).update!(current_quantity: 10, reserved_quantity: 0)
  end

  it "allows customers to view only their own orders" do
    other_order = Order.create!(user: other_customer, status: "pending", total_amount: 1)
    login_as(customer)

    get customer_orders_path
    expect(response.body).to include(order.order_number)
    expect(response.body).not_to include(other_order.order_number)

    get customer_order_path(other_order)
    expect(response).to have_http_status(:not_found)
  end

  it "allows merchants to view only order items for their supplier" do
    other_order = Order.create!(user: customer, status: "confirmed", total_amount: 3)
    other_order.order_items.create!(product: other_product, supplier: other_supplier, quantity: 1, unit_price: 3, total_amount: 3)
    login_as(merchant_user)

    get merchant_orders_path

    expect(response).to have_http_status(:success)
    expect(response.body).to include(order.order_number)
    expect(response.body).not_to include(other_order.order_number)
  end

  it "deducts at confirmation and never deducts again at shipment" do
    item = order.order_items.first
    login_as(merchant_user)

    patch merchant_order_path(item), params: { fulfillment_status: "processing" }
    expect(item.reload.fulfillment_status).to eq("processing")
    expect(product.stock_levels.sole.current_quantity).to eq(8)
    expect(StockMovement.sole.signed_quantity).to eq(-2)

    patch merchant_order_path(item), params: { fulfillment_status: "packed" }
    expect(item.reload.fulfillment_status).to eq("packed")

    expect do
      patch merchant_order_path(item), params: { fulfillment_status: "shipped" }
    end.not_to change(StockMovement, :count)

    expect(item.reload.fulfillment_status).to eq("shipped")
    expect(product.stock_levels.first.current_quantity).to eq(8)
    expect(order.reload.status).to eq("shipped")
  end

  it "confirms every line together or leaves the entire order pending" do
    login_as(merchant_user)
    item = order.order_items.first
    part = Product.create!(name: "Nut", sku: "NUT", category: category, supplier: supplier)
    level = part.stock_levels.create!(location: location, current_quantity: 5, reserved_quantity: 4)
    second = order.order_items.create!(product: part, supplier: supplier, quantity: 2, unit_price: 1, total_amount: 2)
    confirm = -> { patch merchant_order_path(item), params: { fulfillment_status: "processing" } }
    expect { confirm.call }.not_to change(StockMovement, :count)
    expect(order.order_items.pluck(:fulfillment_status).uniq).to eq(["pending"])
    expect(product.stock_levels.sole.current_quantity).to eq(10)
    level.update!(reserved_quantity: 3)
    expect { 2.times { confirm.call } }.to change(StockMovement, :count).by(2)
    expect(level.reload.available_quantity).to eq(0)
    expect(second.reload.fulfillment_status).to eq("processing")
    expect(item.reload.fulfillment_status).to eq("processing")
    patch merchant_order_path(item), params: { fulfillment_status: "packed" }
    patch merchant_order_path(item), params: { fulfillment_status: "shipped" }
    expect(order.reload.status).to eq("partially_fulfilled")
    patch merchant_order_path(second), params: { fulfillment_status: "cancelled" }
    expect(order.reload.status).to eq("shipped")
    expect(level.reload.current_quantity).to eq(5)
    expect(product.stock_levels.sole.current_quantity).to eq(8)
  end

  it "restores only undelivered allocations after partial shipment, including split sites" do
    login_as(merchant_user)
    item = order.order_items.first
    level = product.stock_levels.sole
    level.update!(reserved_quantity: 9)
    overflow = Location.create!(name: "Overflow")
    second = product.stock_levels.find_by!(location: overflow)
    second.update!(current_quantity: 1)
    patch merchant_order_path(item), params: { fulfillment_status: "processing" }
    expect([level.reload.available_quantity, second.reload.available_quantity]).to eq([0, 0])
    patch merchant_order_path(item), params: { fulfillment_status: "packed" }
    patch merchant_order_path(item), params: { fulfillment_status: "shipped", shipped_quantity: 3 }
    expect(item.reload.fulfillment_status).to eq("packed")
    2.times { patch merchant_order_path(item), params: { fulfillment_status: "shipped", shipped_quantity: 1 } }
    expect(item.reload.shipped_quantity).to eq(1)
    expect(order.reload.status).to eq("partially_fulfilled")
    2.times { patch merchant_order_path(item), params: { fulfillment_status: "cancelled" } }
    expect(item.reload.shipped_quantity).to eq(1)
    expect(item.cancelled_quantity).to eq(1)
    expect([level.reload.current_quantity, second.reload.current_quantity]).to eq([9, 1])
    expect(StockMovement.order(:id).map(&:signed_quantity)).to eq([-1, -1, 1])
  end

  it "reverses the entire confirmed line exactly once on cancellation" do
    login_as(merchant_user)
    item = order.order_items.first
    patch merchant_order_path(item), params: { fulfillment_status: "processing" }
    2.times { patch merchant_order_path(item), params: { fulfillment_status: "cancelled" } }
    expect(order.reload.status).to eq("cancelled")
    expect(product.stock_levels.sole.current_quantity).to eq(10)
    expect(StockMovement.order(:id).map(&:signed_quantity)).to eq([-2, 2])
  end

  it "keeps fulfillment progress on late payment and finishes a line in two shipments" do
    login_as(merchant_user)
    item = order.order_items.first
    order.update!(status: "pending")
    payment = order.payments.create!(amount: 10, currency: order.currency, provider: "manual", status: "pending")
    patch merchant_order_path(item), params: { fulfillment_status: "processing" }
    patch merchant_order_path(item), params: { fulfillment_status: "packed" }
    patch merchant_order_path(item), params: { fulfillment_status: "shipped", shipped_quantity: 1 }
    PaymentService.new(order).mark_paid!(payment)
    expect(order.reload.status).to eq("partially_fulfilled")
    patch merchant_order_path(item), params: { fulfillment_status: "shipped", shipped_quantity: 2 }
    expect(item.reload.shipped_quantity).to eq(2)
    expect(order.reload.status).to eq("shipped")
    expect(product.stock_levels.sole.current_quantity).to eq(8)
    expect(StockMovement.count).to eq(1)
    login_as(customer)
    get customer_order_path(order)
    expect(response.body).to include("Shipped 2", "Cancelled 0")
  end

  it "denies a viewer confirmation even when the order belongs to the selected merchant" do
    owner = create_authenticated_user(role: "customer")
    account = Account.create_with_owner!(creator: owner, account_type: "enterprise_merchant", name: "Hardware")
    MerchantProfile.create!(account: account, supplier: supplier, display_name: "Hardware")
    viewer = create_authenticated_user(role: "customer")
    account.add_member!(viewer, role: "viewer")
    login_as(viewer)
    get merchant_orders_path
    expect(response.body).not_to include("Confirm entire order")
    patch merchant_order_path(order.order_items.first), params: { fulfillment_status: "processing" }
    expect(response).to have_http_status(:forbidden)
    expect(StockMovement.count).to eq(0)
  end

  it "never confirms another supplier's lines through a mixed legacy order" do
    login_as(merchant_user)
    item = order.order_items.first
    order.order_items.create!(product: other_product, supplier: other_supplier, quantity: 1, unit_price: 3, total_amount: 3)
    patch merchant_order_path(item), params: { fulfillment_status: "processing" }
    expect(StockMovement.count).to eq(0)
    expect(item.reload.fulfillment_status).to eq("pending")
  end

  it "preserves reserved stock and retries safely after a failed shipment" do
    login_as(merchant_user)
    item = order.order_items.first
    item.update!(fulfillment_status: "packed")
    level = product.stock_levels.sole
    level.update!(reserved_quantity: 9)
    ship = -> { patch merchant_order_path(item), params: { fulfillment_status: "shipped" } }
    expect { ship.call }.not_to change(StockMovement, :count)
    expect(level.reload.current_quantity).to eq(10)
    expect(item.reload.fulfillment_status).to eq("packed")
    level.update!(reserved_quantity: 8)
    expect { 2.times { ship.call } }.to change(StockMovement, :count).by(1)
    expect(StockMovement.sole.signed_quantity).to eq(-2)
    expect(level.reload.available_quantity).to eq(0)
  end

  it "selects by available stock instead of the largest physical balance" do
    login_as(merchant_user)
    item = order.order_items.first
    item.update!(fulfillment_status: "packed")
    original = product.stock_levels.sole
    original.update!(reserved_quantity: 10)
    alternative = Location.create!(name: "Overflow")
    available = product.stock_levels.find_by!(location: alternative)
    available.update!(current_quantity: 4)
    patch merchant_order_path(item), params: { fulfillment_status: "shipped" }
    expect(available.reload.current_quantity).to eq(2)
    expect(original.reload.current_quantity).to eq(10)
    expect(StockMovement.sole.source_location).to eq(alternative)
  end

  it "rejects invalid fulfillment transitions" do
    item = order.order_items.first
    login_as(merchant_user)

    patch merchant_order_path(item), params: { fulfillment_status: "shipped" }

    expect(response).to redirect_to(merchant_orders_path)
    expect(item.reload.fulfillment_status).to eq("pending")
  end

  it "prevents merchants from updating another supplier's order item" do
    other_order = Order.create!(user: customer, status: "confirmed", total_amount: 3)
    other_item = other_order.order_items.create!(product: other_product, supplier: other_supplier, quantity: 1, unit_price: 3, total_amount: 3)
    login_as(merchant_user)

    patch merchant_order_path(other_item), params: { fulfillment_status: "processing" }

    expect(response).to have_http_status(:not_found)
    expect(other_item.reload.fulfillment_status).to eq("pending")
  end
end
