module Merchant
  class ReservationsController < BaseController
    before_action -> { require_merchant_permission(:adjust_stock) }
    before_action :load_stock

    rescue_from StockPosting::Invalid do |error|
      redirect_to merchant_inventory_path, alert: error.message, status: :see_other
    end

    def create
      result = @posting.reserve!(level: @level, quantity: params[:quantity], token: params[:token], reason: params[:reason])
      notice = result == :duplicate ? "Reservation already processed." : "Stock reserved."
      redirect_to merchant_inventory_path, notice: notice, status: :see_other
    end

    def release
      @posting.release!(level: @level, reservation_id: params[:reservation_id])
      redirect_to merchant_inventory_path, notice: "Reservation released.", status: :see_other
    end

    private

    def load_stock
      raise ActiveRecord::RecordNotFound unless current_merchant_account

      @level = merchant_stock_levels.where(account: current_merchant_account).find(params[:id])
      @posting = StockPosting.new(product: @level.product, actor: current_user)
    end
  end
end
