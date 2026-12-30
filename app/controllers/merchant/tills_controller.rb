module Merchant
  class TillsController < BaseController
    before_action -> { head :forbidden unless current_merchant_account }
    layout -> { request.headers["Turbo-Frame"] == "inventory-register-form" ? "inventory_register" : "inventory_business" }
    def new
      InventoryTill.authorize!(current_merchant_account, current_user)
      @locations = Location.where(account: current_merchant_account).order(:name)
    end

    def create
      InventoryTill.open!(account: current_merchant_account, actor: current_user,
        location: Location.where(account: current_merchant_account).find(InventoryTill.id!(params[:location_id])), opening_float: params[:opening_float], token: params[:token])
      redirect_to merchant_sales_path, notice: "Register opened.", status: :see_other
    rescue StockPosting::Invalid, ActiveRecord::RecordInvalid => error
      redirect_to new_merchant_till_path, alert: error.message, status: :see_other
    end

    def show
      InventoryTill.authorize!(current_merchant_account, current_user)
      @till = InventoryTillSession.where(account: current_merchant_account, user: current_user).find(params[:id])
      @count = @till.inventory_till_count
    end

    def close
      InventoryTill.close!(account: current_merchant_account, actor: current_user, session_id: params[:id], token: params[:token],
        counted_cash: params[:counted_cash], cash_added: params[:cash_added], cash_removed: params[:cash_removed], notes: params[:notes])
      redirect_to merchant_till_path(params[:id]), notice: "Till count recorded.", status: :see_other
    rescue StockPosting::Invalid, ActiveRecord::RecordInvalid => error
      redirect_to merchant_till_path(params[:id]), alert: error.message, status: :see_other
    end
  end
end
