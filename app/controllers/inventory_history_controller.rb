# Read-only access to historical operations removed in 772d292.
class InventoryHistoryController < ApplicationController
  before_action :authorize_history

  def sales
    @sales = sales_scope.includes(:product, :location).order(transaction_date: :desc)
      .offset((helpers.page_number - 1) * 25).limit(25)
  end

  def sale
    @sale = sales_scope.includes(:product, :location, :user).find(params[:id])
  end

  def forecasts
    @forecasts = DemandForecast.where(product: history_products, location: history_locations).includes(:product, :location)
    @forecasts = @forecasts.where(forecast_date: Date.iso8601(params[:from])..) if params[:from].present?
    @forecasts = @forecasts.where(forecast_date: ..Date.iso8601(params[:to])) if params[:to].present?
    @forecasts = @forecasts.order(forecast_date: :desc).offset((helpers.page_number - 1) * 25).limit(25)
  rescue Date::Error
    redirect_to forecasting_path, alert: "Enter valid dates."
  end

  private

  def authorize_history
    permission = action_name == "forecasts" ? :manage_inventory : :manage_orders
    allowed = if current_merchant_account || legacy_supplier_merchant?
      can_manage_merchant?(permission)
    else
      can_adjust_inventory?
    end
    head :forbidden unless allowed
  end

  def history_products
    if current_merchant_account
      Product.where(account: current_merchant_account).or(Product.where(account_id: nil, supplier: merchant_compatible_suppliers))
    elsif legacy_supplier_merchant?
      Product.where(supplier: merchant_compatible_suppliers)
    else
      Product.joins(:stock_levels).where(stock_levels: { location_id: accessible_locations.select(:id) }).distinct
    end
  end

  def history_locations
    (current_merchant_account || legacy_supplier_merchant?) ? Location.where(account: current_merchant_account) : accessible_locations
  end

  def sales_scope
    SalesTransaction.where(product: history_products, location: history_locations)
  end
end
