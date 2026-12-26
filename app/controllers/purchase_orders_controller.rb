# Preserve the historical back-office URL with its existing platform permission gate.
class PurchaseOrdersController < Merchant::PurchaseOrdersController
  skip_before_action :require_merchant_access

  private

  def require_procurement_access
    head :forbidden unless can_manage_suppliers? && can_adjust_inventory?
  end

  def orders
    PurchaseOrder.where(supplier: @suppliers)
  end

  def load_purchase_context
    @suppliers = manageable_suppliers
    @products = Product.where(supplier: @suppliers).order(:name)
    @locations = accessible_locations
    @purchase_path = "/purchase_orders"
  end
end
