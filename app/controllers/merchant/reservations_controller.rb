module Merchant
  class ReservationsController < BaseController
    before_action -> { require_merchant_permission(:adjust_stock) }
    before_action :load_stock

    rescue_from StockPosting::Invalid do |error|
      redirect_to merchant_inventory_path, alert: error.message, status: :see_other
    end

    def create
      result = @posting.reserve!(level: @level, quantity: params[:quantity], token: params[:token],
        reason: params[:reason], expires_at: expiry_time)
      notice = result == :duplicate ? "Reservation already processed." : "Stock reserved."
      redirect_to merchant_inventory_path, notice: notice, status: :see_other
    end

    def release
      @posting.release!(level: @level, reservation_id: params[:reservation_id], reason: params[:release_reason])
      redirect_to merchant_inventory_path, notice: "Reservation released.", status: :see_other
    end

    private

    def expiry_time
      value = params[:expires_at].to_s
      return if value.blank?

      date = DateTime.strptime(value, "%Y-%m-%dT%H:%M")
      raise ArgumentError unless date.strftime("%Y-%m-%dT%H:%M") == value

      date.to_time.utc
    rescue ArgumentError
      raise StockPosting::Invalid, "Enter a valid expiry date and time in UTC."
    end

    def load_stock
      raise ActiveRecord::RecordNotFound unless current_merchant_account

      @level = merchant_stock_levels.where(account: current_merchant_account).find(params[:id])
      @posting = StockPosting.new(product: @level.product, actor: current_user)
    end
  end
end
