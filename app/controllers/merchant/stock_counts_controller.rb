module Merchant
  class StockCountsController < BaseController
    before_action -> { require_merchant_permission(:adjust_stock) }
    before_action :load_count, only: [:show, :update, :cancel]

    rescue_from StockPosting::Invalid do |error|
      redirect_to @count ? merchant_stock_count_path(@count) : merchant_stock_counts_path,
        alert: error.message, status: :see_other
    end

    def index
      @sites = sites.order(:name)
      @counts = counts.includes(:location).order(id: :desc)
    end

    def create
      count = StockCount.start!(location: sites.find(params[:location_id]), account: current_merchant_account, actor: current_user)
      redirect_to merchant_stock_count_path(count), status: :see_other
    end

    def show
      @lines = @count.lines.includes(stock_level: :product).order(:id)
    end

    def update
      values = params[:observed]
      raise StockPosting::Invalid, "Enter all observed counts." unless values.is_a?(ActionController::Parameters)

      @count.post!(actor: current_user, observed: values, reason: params[:reason].to_s.strip)
      redirect_to merchant_stock_count_path(@count), status: :see_other
    end

    def cancel
      @count.with_lock { @count.update!(status: "cancelled") if @count.status == "open" }
      redirect_to merchant_stock_counts_path, status: :see_other
    end

    private

    def sites
      current_merchant_account ? Location.where(account: current_merchant_account) : Location.none
    end

    def counts
      StockCount.where(account: current_merchant_account, location: sites)
    end

    def load_count
      @count = counts.find(params[:id])
    end
  end
end
