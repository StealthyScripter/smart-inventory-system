class LocationsController < ApplicationController
  layout -> { inventory_modal_request? ? "inventory_modal" : suite_product.in?(%w[property patient]) ? "application" : helpers.merchant_workspace_navigation? ? "inventory_business" : customer? ? "inventory_marketplace" : "application" }
  before_action :require_back_office_access, unless: :can_manage_locations?
  before_action :set_location, only: [:show, :edit, :update, :destroy]
  before_action :require_location_management_permission, only: [:new, :create, :edit, :update]
  before_action :require_delete_permission, only: [:destroy]
  before_action :load_manager_options, only: [:new, :create, :edit, :update]

  def index
    @locations = location_scope.includes(:manager, :stock_levels).order(:name)
  end

  def show
  end

  def new
    @location = location_scope.new
  end

  def create
    @location = location_scope.new(location_params)

    if @location.save
      redirect_to @location, notice: "Location was successfully created."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @location.update(location_params)
      redirect_to @location, notice: "Location was successfully updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @location.destroy
    redirect_to locations_url, notice: "Location was successfully deleted."
  end

  private

  def set_location
    @location = location_scope.find(params[:id])
  end

  def location_scope
    return Location.all if admin? || regional_manager?
    return Location.where(account: current_merchant_account) if can_manage_locations?

    accessible_locations
  end

  def load_manager_options
    @users = User.with_roles("admin", "regional_manager", "location_manager").order(:first_name, :last_name)
    if @location&.account || (can_manage_locations? && !admin? && !regional_manager?)
      account = @location&.account || current_merchant_account
      @users = @users.where(id: account.account_memberships.active.select(:user_id))
    end
  end

  def location_params
    params.require(:location).permit(:name, :address, :manager_id)
  end
end
