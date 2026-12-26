require "rails_helper"
RSpec.describe "Merchant partial procurement", type: :request do
  let!(:owner) { create_authenticated_user(role: "supplier") }
  let!(:account) { Account.create_with_owner!(creator: owner, name: "Receipt business", account_type: "enterprise_merchant") }
  let!(:shop) { Supplier.create!(name: "Receipt shop") }
  let!(:profile) { MerchantProfile.create!(account: account, supplier: shop, display_name: account.name) }
  let!(:vendor) { Supplier.create!(owner_account: account, name: "Procurement vendor") }
  let!(:location) { Location.create!(account: account, name: "Receipt site") }
  let!(:product) { Product.create!(account: account, supplier: shop, category: Category.create!(name: "Receipt category"), name: "Receipt item", sku: "RECEIPT-ITEM", unit_cost: 9) }
  before do
    SupplierProduct.create!(account: account, supplier: vendor, product: product)
    login_as(owner)
  end
  def create_order
    post merchant_purchase_orders_path, params: { purchase_order: { supplier_id: vendor.id, receipt_token: "46ac1a41-a6e1-4576-80e0-46ad73b79157", receiving_location_id: location.id,
      purchase_order_items_attributes: [{ product_id: product.id, quantity: 5, unit_cost: "3.50" }] } }
    PurchaseOrder.sole
  end
  def post_receipt(order, quantity, token = SecureRandom.uuid)
    patch merchant_purchase_order_path(order), params: { operation: "receive", location_id: location.id, receipt_token: token,
      quantities: { order.purchase_order_items.sole.id.to_s => quantity } }
  end
  it "receives partial quantities atomically, retains prices and rejects overreceipts and retries" do
    order = create_order
    expect(create_order).to eq(order)
    expect(order.account).to eq(account)
    expect(StockMovement.count).to eq(0)
    patch merchant_purchase_order_path(order), params: { operation: "order" }
    expect(StockMovement.count).to eq(0)
    patch merchant_purchase_order_path(order), params: { operation: "receive", location_id: location.id, quantities: ["invalid"] }
    expect(PurchaseReceipt.count).to eq(0)
    token = SecureRandom.uuid
    post_receipt(order, 2, token)
    expect(order.reload.status).to eq("partially_received")
    expect(product.stock_levels.sole.current_quantity).to eq(2)
    post_receipt(order, 2, token)
    expect(PurchaseReceipt.count).to eq(1)
    post_receipt(order, 3, token)
    expect(PurchaseReceipt.count).to eq(1)
    post_receipt(order, 4)
    expect(product.stock_levels.sole.current_quantity).to eq(2)
    product.update!(unit_cost: 99)
    SupplierProduct.where(supplier: vendor).delete_all
    post_receipt(order, 3)
    expect(order.reload.status).to eq("received")
    expect(product.stock_levels.sole.current_quantity).to eq(5)
    expect(StockMovement.where(reference: order).pluck(:unit_cost)).to eq([3.5, 3.5])
    expect(order.purchase_receipts.count).to eq(2)
    expect(BusinessExpense.count).to eq(0)
    expect { order.purchase_receipts.first.update!(reference: "Changed") }.to raise_error(ActiveRecord::ReadOnlyRecord)
    get merchant_purchase_order_path(order)
    expect(response.body).to include("Receipt history", "3.50")
  end
  it "cancels an unreceived purchase without changing stock and rejects foreign suppliers" do
    order = create_order
    patch merchant_purchase_order_path(order), params: { operation: "cancel" }
    post_receipt(order, 1)
    expect(PurchaseReceipt.count).to eq(0)
    expect(StockMovement.count).to eq(0)
    foreign = Supplier.create!(owner_account: Account.create!(name: "Foreign procurement", account_type: "enterprise_merchant"), name: "Foreign vendor")
    post merchant_purchase_orders_path, params: { purchase_order: { supplier_id: foreign.id } }
    expect(response).to have_http_status(:not_found)
  end
  it "rolls back receipt records when a stock posting fails" do
    order = create_order
    order.update!(status: "ordered")
    allow_any_instance_of(StockPosting).to receive(:purchase_receipt!).and_raise(StockPosting::Invalid, "Failed receipt")
    post_receipt(order, 2)
    expect(order.reload.status).to eq("ordered")
    expect(PurchaseReceipt.count).to eq(0)
    expect(PurchaseReceiptLine.count).to eq(0)
    expect(StockMovement.count).to eq(0)
  end
end
