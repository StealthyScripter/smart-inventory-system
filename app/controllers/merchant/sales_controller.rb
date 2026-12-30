module Merchant
  class SalesController < BaseController
    before_action :require_sales_access

    def index
      @products = products.active_records.where.not(marketplace_status: "archived").includes(:category, :featured_image_attachment, stock_levels: :location).order(:name)
      @locations = locations.order(:name)
      @customers = restricted_pos? ? MerchantCustomer.none : MerchantCustomer.where(account: current_merchant_account, archived_at: nil).order(:name)
      @till_sessions = InventoryTillSession.open_sessions.where(account: current_merchant_account, user: current_user).includes(:location)
      @last_receipt = receipt_scope.order(id: :desc).first
      legacy = SalesTransaction.where(store_sale_id: nil, product: products, location: locations).includes(:product, :location)
      receipts = receipt_scope.includes(:location, sales_transactions: :product)
      legacy = legacy.where(user: current_user) if restricted_pos?
      if params[:q].present?
        matches = products.search(params[:q])
        legacy = legacy.where(product: matches)
        receipts = receipts.where(id: SalesTransaction.where(product: matches).select(:store_sale_id))
      end
      if params[:location_id].present?
        legacy = legacy.where(location_id: params[:location_id])
        receipts = receipts.where(location_id: params[:location_id])
      end
      count = [params[:page].to_i, 1].max * 25
      direction = params[:sort] == "oldest" ? :asc : :desc
      rows = legacy.order(transaction_date: direction, id: direction).limit(count).to_a + receipts.order(transaction_date: direction, id: direction).limit(count).to_a
      rows.sort_by! { |row| [row.transaction_date.to_f, row.class.name, row.id] }
      rows.reverse! if direction == :desc
      @sales = rows.slice(count - 25, 25) || []
      @payments = InventorySalePayment.where(store_sale: @sales.grep(StoreSale)).index_by(&:store_sale_id)
    end

    def show
      @sale = receipt_scope.includes(sales_transactions: :product).find(params[:id])
      @payment = InventorySalePayment.find_by(store_sale: @sale)
    end

    def create
      return head :forbidden if restricted_pos? && (params[:payment].blank? || params[:items].blank? || params[:merchant_customer_id].present?)
      if params[:items].present?
        submitted = params.require(:items)
        unless submitted.is_a?(Array) && submitted.all? { |line| line.is_a?(ActionController::Parameters) }
          raise StockPosting::Invalid, "Choose valid product lines."
        end
        customer = MerchantCustomer.where(account: current_merchant_account, archived_at: nil).find(params[:merchant_customer_id]) if params[:merchant_customer_id].present?
        arguments = { account: current_merchant_account, actor: current_user, location: locations.find(InventoryTill.id!(params[:location_id])),
          token: params[:token], items: submitted.map { |line| line.permit(:product_id, :quantity).to_h.symbolize_keys },
          customer: customer, customer_name: params[:customer_name] }
        sale = if params[:payment].present?
          submitted_payment = params.require(:payment)
          payment = { session_id: submitted_payment.require(:session_id), payment_method: submitted_payment.require(:payment_method), tendered: submitted_payment.require(:tendered) }
          InventoryPosPosting.call(**arguments, **payment)
        else
          StoreSalePosting.call(**arguments)
        end
        return redirect_to merchant_sale_path(sale), notice: "Sale recorded.", status: :see_other
      end
      product = products.find(params[:product_id])
      StockPosting.new(product: product, actor: current_user).sell!(
        location: locations.find(params[:location_id]), quantity: params[:quantity],
        token: params[:token], customer: params[:customer_name]
      )
      redirect_to merchant_sales_path, notice: "Sale recorded.", status: :see_other
    rescue StockPosting::Invalid => error
      redirect_to merchant_sales_path, alert: error.message, status: :see_other
    rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique
      redirect_to merchant_sales_path, alert: "Check the sales history before retrying.", status: :see_other
    end

    private

    def require_sales_access
      head :forbidden unless current_merchant_account && (can_manage_merchant?(:operate_pos) || (can_manage_merchant?(:manage_orders) && can_manage_merchant?(:adjust_stock)))
    end

    def restricted_pos?
      current_account_membership(current_merchant_account)&.role.in?(%w[cashier employee])
    end

    def receipt_scope
      scope = StoreSale.where(account: current_merchant_account)
      restricted_pos? ? scope.where(user: current_user) : scope
    end

    def products
      merchant_products.where(account: current_merchant_account)
    end

    def locations
      Location.where(account: current_merchant_account)
    end
  end
end
