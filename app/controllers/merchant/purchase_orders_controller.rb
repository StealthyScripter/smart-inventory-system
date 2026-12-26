module Merchant
  class PurchaseOrdersController < BaseController
    before_action :require_procurement_access
    before_action :load_purchase_context

    def index
      scope = orders.includes(:supplier)
      scope = scope.where(status: params[:status]) if PurchaseOrder::STATUSES.include?(params[:status])
      @orders = scope.order(created_at: :desc, id: :desc).offset(([params[:page].to_i, 1].max - 1) * 25).limit(25)
    end

    def show
      @order = orders.find(params[:id])
    end

    def new
      @order = PurchaseOrder.new
      3.times { @order.purchase_order_items.build }
    end

    def create
      data = params.require(:purchase_order).permit(:supplier_id, :expected_delivery_date,
        purchase_order_items_attributes: [:product_id, :quantity, :unit_cost])
      supplier = @suppliers.find(data.delete(:supplier_id))
      @order = PurchaseOrder.new(data.merge(supplier: supplier, user: current_user))
      if @order.purchase_order_items.empty?
        @order.errors.add(:base, "Add at least one product")
        return render :new, status: :unprocessable_content
      end
      saved = false
      PurchaseOrder.transaction do
        saved = @order.save
        AuditLog.record!(actor: current_user, auditable: @order, action: "purchase_created") if saved
      end
      if saved
        redirect_to "#{@purchase_path}/#{@order.id}", status: :see_other
      else
        render :new, status: :unprocessable_content
      end
    end

    def update
      @order = orders.find(params[:id])
      @order.with_lock do
        if params[:operation] == "receive"
          PurchaseOrderReceiving.call(@order, location: @locations.find(params[:location_id]), actor: current_user)
        elsif params[:operation].in?(%w[order cancel])
          @order.update!(status: params[:operation] == "order" ? "ordered" : "cancelled")
          AuditLog.record!(actor: current_user, auditable: @order, action: "purchase_#{@order.status}")
        else
          return head :unprocessable_content
        end
      end
      redirect_to "#{@purchase_path}/#{@order.id}", status: :see_other, notice: "Purchase updated."
    rescue StockPosting::Invalid, ActiveRecord::RecordInvalid => error
      redirect_to "#{@purchase_path}/#{@order.id}", status: :see_other, alert: error.message
    end

    private

    def require_procurement_access
      head :forbidden unless can_manage_merchant?(:manage_catalog) && can_manage_merchant?(:adjust_stock)
    end

    def load_purchase_context
      @suppliers = merchant_suppliers
      @products = merchant_products.order(:name)
      @locations = Location.where(account: current_merchant_account).order(:name)
      @purchase_path = "/merchant/purchase_orders"
    end

    def orders
      PurchaseOrder.where(supplier: @suppliers)
    end
  end
end
