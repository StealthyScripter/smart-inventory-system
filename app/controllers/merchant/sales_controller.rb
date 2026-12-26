module Merchant
  class SalesController < BaseController
    before_action :require_sales_access

    def index
      @products = products.includes(:category).order(:name)
      @locations = locations.order(:name)
      @customers = MerchantCustomer.where(account: current_merchant_account, archived_at: nil).order(:name)
      legacy = SalesTransaction.where(store_sale_id: nil, product: products, location: locations).includes(:product, :location)
      receipts = StoreSale.where(account: current_merchant_account).includes(:location, sales_transactions: :product)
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
    end

    def show
      @sale = StoreSale.where(account: current_merchant_account).includes(sales_transactions: :product).find(params[:id])
    end

    def create
      if params[:items].present?
        submitted = params.require(:items)
        unless submitted.is_a?(Array) && submitted.all? { |line| line.is_a?(ActionController::Parameters) }
          raise StockPosting::Invalid, "Choose valid product lines."
        end
        customer = MerchantCustomer.where(account: current_merchant_account, archived_at: nil).find(params[:merchant_customer_id]) if params[:merchant_customer_id].present?
        sale = StoreSalePosting.call(account: current_merchant_account, actor: current_user, location: locations.find(params[:location_id]),
          token: params[:token], items: submitted.map { |line| line.permit(:product_id, :quantity).to_h.symbolize_keys },
          customer: customer, customer_name: params[:customer_name])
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
      head :forbidden unless current_merchant_account && can_manage_merchant?(:manage_orders) && can_manage_merchant?(:adjust_stock)
    end

    def products
      merchant_products.where(account: current_merchant_account)
    end

    def locations
      Location.where(account: current_merchant_account)
    end
  end
end
