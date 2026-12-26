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
      @order = PurchaseOrder.new(receipt_token: SecureRandom.uuid)
      3.times { @order.purchase_order_items.build }
    end

    def create
      data = params.require(:purchase_order).permit(:supplier_id, :expected_delivery_date, :receiving_location_id, :receipt_token,
        purchase_order_items_attributes: [:product_id, :quantity, :unit_cost])
      supplier = @suppliers.find(data.delete(:supplier_id))
      @locations.find(data[:receiving_location_id]) if data[:receiving_location_id].present?
      @order = PurchaseOrder.new(data.merge(supplier: supplier, user: current_user, account: current_merchant_account || supplier.merchant_account))
      if @order.purchase_order_items.empty?
        @order.errors.add(:base, "Add at least one product")
        return render :new, status: :unprocessable_content
      end
      saved = false
      PurchaseOrder.transaction do
        @order.account&.lock!
        if data[:receipt_token].present?
          return head :bad_request unless data[:receipt_token].match?(/\A[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\z/)
          previous = orders.find_by(receipt_token: data[:receipt_token])
          if previous
            original = previous.purchase_order_items.order(:product_id).map { |line| [line.product_id, line.quantity, line.unit_cost] }
            submitted = @order.purchase_order_items.sort_by(&:product_id).map { |line| [line.product_id, line.quantity, line.unit_cost] }
            return head :conflict unless previous.supplier_id == supplier.id && previous.receiving_location_id == @order.receiving_location_id && previous.expected_delivery_date == @order.expected_delivery_date && original == submitted
            return redirect_to "#{@purchase_path}/#{previous.id}", status: :see_other
          end
        end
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
          quantities = params[:quantities]
          if quantities
            raise StockPosting::Invalid, "Enter valid receipt quantities." unless quantities.is_a?(ActionController::Parameters)
            allowed = @order.purchase_order_items.pluck(:id).map(&:to_s)
            raise StockPosting::Invalid, "Choose only products from this purchase." unless (quantities.keys - allowed).empty?
            quantities = quantities.permit(*allowed).to_h
          end
          PurchaseOrderReceiving.call(@order, location: @locations.find(params[:location_id]), actor: current_user, quantities: quantities, token: params[:receipt_token])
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
      @suppliers = Supplier.where(owner_account: current_merchant_account, contact_archived_at: nil).or(Supplier.where(id: merchant_suppliers.select(:id), contact_archived_at: nil)).order(:name)
      @products = merchant_products.order(:name)
      @locations = Location.where(account: current_merchant_account).order(:name)
      @purchase_path = "/merchant/purchase_orders"
    end

    def orders
      return PurchaseOrder.where(supplier: merchant_suppliers) unless current_merchant_account
      PurchaseOrder.where(account: current_merchant_account).or(PurchaseOrder.where(account: nil, supplier: merchant_suppliers))
    end
  end
end
