class InventoryController < ApplicationController
  before_action :require_back_office_access
  before_action :require_inventory_adjustment_permission, only: [:adjust_stock]

  def index
    @stock_levels = scoped_stock_levels
    @locations = viewable_locations
  end

  def adjust_stock
    product = Product.find(params[:product_id])
    location = Location.find(params[:location_id])

    unless can_access_location?(location)
      redirect_to inventory_path, alert: "You can only adjust stock in your assigned location."
      return
    end

    movement = StockPosting.new(product: product, actor: current_user).adjust!(
      location: location, quantity: params[:quantity], token: params[:token], expected: params[:expected_quantity], reason: params[:reason]
    )
    redirect_to inventory_path, notice: movement ? "Stock level updated successfully." : "Stock level was already up to date."
  rescue StockPosting::Invalid => error
    redirect_to inventory_path, alert: error.message
  rescue ActiveRecord::RecordInvalid
    redirect_to inventory_path, alert: "Failed to update stock level."
  end

  private

  def scoped_stock_levels
    StockLevel.joins(:product, :location)
              .includes(:product, :location)
              .where(location: accessible_locations)
              .order("products.name ASC, locations.name ASC")
  end
end
