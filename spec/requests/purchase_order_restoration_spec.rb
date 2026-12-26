require "rails_helper"

RSpec.describe "Restored supplier procurement", type: :request do
  let(:owner) { create_authenticated_user(role: "supplier") }
  let!(:account) { Account.create_with_owner!(creator: owner, name: "Procurement Shop", account_type: "enterprise_merchant") }
  let!(:supplier) { Supplier.create!(name: "Procurement Supplier") }
  let!(:profile) { MerchantProfile.create!(account: account, supplier: supplier, display_name: "Procurement Shop") }
  let!(:location) { Location.create!(name: "Procurement receiving", account: account) }
  let!(:category) { Category.create!(name: "Procurement goods") }
  let!(:product) { Product.create!(name: "Procurement fastener", sku: "PROC-1", category: category, supplier: supplier, account: account, selling_price: 12, unit_cost: 3) }
  before { login_as(owner) }

  def create_purchase(quantity: 5)
    post merchant_purchase_orders_path, params: { purchase_order: { supplier_id: supplier.id,
      purchase_order_items_attributes: { "0" => { product_id: product.id, quantity: quantity, unit_cost: "3.25" } } } }
  end

  it "creates price snapshots, sends, receives atomically and safely retries receipt" do
    create_purchase
    expect(response).to have_http_status(:see_other)
    order = PurchaseOrder.sole
    expect(order.total_amount).to eq(BigDecimal("16.25"))
    expect(order.account).to eq(account)
    expect(order.purchase_order_items.sole.total_cost).to eq(BigDecimal("16.25"))
    get merchant_purchase_order_path(order)
    expect(response.body).to include("Mark ordered", "Procurement fastener")
    PurchaseOrder.where(id: order.id).update_all(account_id: nil)
    get merchant_purchase_order_path(order)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(order.order_number)
    PurchaseOrder.where(id: order.id).update_all(account_id: account.id)
    patch merchant_purchase_order_path(order), params: { operation: "order" }
    expect(order.reload.status).to eq("ordered")
    patch merchant_purchase_order_path(order), params: { operation: "receive", location_id: location.id }
    expect(order.reload.status).to eq("received")
    expect(product.stock_levels.find_by!(location: location).current_quantity).to eq(5)
    movement = StockMovement.where(reference: order).sole
    expect(movement.signed_quantity).to eq(5)
    expect(movement.account).to eq(account)
    patch merchant_purchase_order_path(order), params: { operation: "receive", location_id: location.id }
    expect(StockMovement.where(reference: order).count).to eq(1)
    expect(product.stock_levels.find_by!(location: location).current_quantity).to eq(5)
    patch merchant_purchase_order_path(order), params: { operation: "cancel" }
    expect(order.reload.status).to eq("received")
    expect(order.purchase_order_items.sole.update(quantity: 8)).to be(false)
    expect(AuditLog.where(auditable: order, action: "purchase_received").count).to eq(1)
    [merchant_purchase_orders_path, new_merchant_purchase_order_path, merchant_purchase_order_path(order)].each do |path|
      get path
      expect(response).to have_http_status(:ok)
    end
  end

  it "rejects a foreign supplier, product and receiving location without stock writes" do
    other = Supplier.create!(name: "Other procurement supplier")
    other_product = Product.create!(name: "Other procurement goods", sku: "PROC-OTHER", supplier: other, category: category)
    post merchant_purchase_orders_path, params: { purchase_order: { supplier_id: other.id } }
    expect(response).to have_http_status(:not_found)
    post merchant_purchase_orders_path, params: { purchase_order: { supplier_id: supplier.id,
      purchase_order_items_attributes: { "0" => { product_id: other_product.id, quantity: 5, unit_cost: 1 } } } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(PurchaseOrder.count).to eq(0)
    create_purchase
    order = PurchaseOrder.sole
    patch merchant_purchase_order_path(order), params: { operation: "order" }
    foreign_location = Location.create!(name: "Foreign receiving")
    expect do
      patch merchant_purchase_order_path(order), params: { operation: "receive", location_id: foreign_location.id }
    end.not_to change(StockMovement, :count)
    expect(response).to have_http_status(:not_found)
    expect(order.reload.status).to eq("ordered")
  end

  it "rolls back all lines if any receipt fails" do
    second = Product.create!(name: "Overflow product", sku: "PROC-OVERFLOW", supplier: supplier, account: account, category: category)
    second.stock_levels.create!(location: location, current_quantity: 2_147_483_647)
    post merchant_purchase_orders_path, params: { purchase_order: { supplier_id: supplier.id,
      purchase_order_items_attributes: { "0" => { product_id: product.id, quantity: 3, unit_cost: 1 },
        "1" => { product_id: second.id, quantity: 1, unit_cost: 1 } } } }
    order = PurchaseOrder.sole
    patch merchant_purchase_order_path(order), params: { operation: "order" }
    expect do
      patch merchant_purchase_order_path(order), params: { operation: "receive", location_id: location.id }
    end.not_to change(StockMovement, :count)
    expect(order.reload.status).to eq("ordered")
    expect(product.stock_levels.find_by(location: location)&.current_quantity.to_i).to eq(0)
  end

  it "denies employee/customer procurement and protects another organization" do
    create_purchase
    order = PurchaseOrder.sole
    account.account_memberships.find_by!(user: owner).update!(role: "employee")
    get merchant_purchase_order_path(order)
    expect(response).to have_http_status(:forbidden)
    post merchant_purchase_orders_path, params: { purchase_order: { supplier_id: supplier.id } }
    expect(response).to have_http_status(:forbidden)
    expect(PurchaseOrder.count).to eq(1)
    other_user = create_authenticated_user(role: "supplier")
    other_account = Account.create_with_owner!(creator: other_user, name: "Other organization", account_type: "enterprise_merchant")
    MerchantProfile.create!(account: other_account, supplier: Supplier.create!(name: "Other organization"), display_name: "Other")
    login_as(other_user)
    get merchant_purchase_order_path(order)
    expect(response).to have_http_status(:not_found)
    login_as(create_authenticated_user(role: "customer"))
    get merchant_purchase_orders_path
    expect(response).to have_http_status(:forbidden)
  end
  it "restores scoped sales and stored forecast history without generating predictions" do
    sale = SalesTransaction.create!(user: owner, product: product, location: location, quantity: 2, unit_price: 12, total_amount: 24, transaction_date: Time.current)
    DemandForecast.create!(product: product, location: location, forecast_date: Date.current, period_type: "weekly", predicted_demand: 8)
    get sales_path
    expect(response.body).to include("Sales history", "Procurement fastener", "$24.00")
    get sale_path(sale)
    expect(response.body).to include("Sale ##{sale.id}")
    get forecasting_path
    expect(response.body).to include("Saved demand forecasts", "Procurement fastener", "Unavailable")
    account.account_memberships.find_by!(user: owner).update!(role: "employee")
    [sales_path, sale_path(sale), forecasting_path].each do |path|
      get path
      expect(response).to have_http_status(:forbidden)
    end
  end
  it "preserves the legacy back-office purchase URL and unowned stock identity" do
    legacy_manager = create_authenticated_user(role: "regional_manager")
    legacy_supplier = Supplier.create!(name: "Legacy procurement supplier")
    legacy_product = Product.create!(name: "Legacy procurement goods", sku: "LEGACY-PROC", category: category, supplier: legacy_supplier)
    legacy_location = Location.create!(name: "Legacy receiving warehouse")
    login_as(legacy_manager)
    post purchase_orders_path, params: { purchase_order: { supplier_id: legacy_supplier.id,
      purchase_order_items_attributes: { "0" => { product_id: legacy_product.id, quantity: 3, unit_cost: 2 } } } }
    expect(response).to have_http_status(:see_other)
    order = PurchaseOrder.sole
    patch purchase_order_path(order), params: { operation: "order" }
    patch purchase_order_path(order), params: { operation: "receive", location_id: legacy_location.id }
    expect(order.reload.status).to eq("received")
    expect(legacy_product.stock_levels.find_by!(location: legacy_location).current_quantity).to eq(3)
    expect(legacy_product.reload.account_id).to be_nil
    expect(StockMovement.where(reference: order).sole.signed_quantity).to eq(3)
    get purchase_order_path(order)
    expect(response.body).to include("Legacy procurement goods")
    legacy_owner = create_authenticated_user(role: "supplier")
    legacy_owner.suppliers << legacy_supplier
    foreign = PurchaseOrder.create!(supplier: Supplier.create!(name: "Unrelated legacy vendor"), user: owner)
    login_as(legacy_owner)
    get merchant_purchase_order_path(order)
    expect(response).to have_http_status(:ok)
    get merchant_purchase_order_path(foreign)
    expect(response).to have_http_status(:not_found)
  end
end
