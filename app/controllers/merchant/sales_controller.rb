module Merchant
  class SalesController < BaseController
    before_action :require_sales_access

    def index
      @products = products.includes(:category).order(:name)
      @locations = locations.order(:name)
      scope = SalesTransaction.where(product: products, location: locations).includes(:product, :location)
      scope = scope.where(product: products.search(params[:q])) if params[:q].present?
      scope = scope.where(location_id: params[:location_id]) if params[:location_id].present?
      @sales = scope.order(transaction_date: (params[:sort] == "oldest" ? :asc : :desc), id: :desc).offset(([params[:page].to_i, 1].max - 1) * 25).limit(25)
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
