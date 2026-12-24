module Merchant
  class SalesController < BaseController
    before_action :require_sales_access

    def index
      @products = products.order(:name)
      @locations = locations.order(:name)
      @sales = SalesTransaction.where(product: products, location: locations).includes(:product, :location).order(id: :desc)
    end

    def create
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
