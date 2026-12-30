class SessionsController < ApplicationController
  layout -> { suite_product == "inventory" || params[:login_context].in?(%w[customer merchant]) ? "inventory_marketplace" : "application" }
  skip_before_action :require_login, only: [ :new, :create ]

  def new
    @login_context = params[:login_context]
  end

  def create
    @login_context = params[:login_context]
    user = User.find_by(email: params[:email])

    if user && user.authenticate(params[:password])
      product = suite_product
      reset_session
      session[:suite_product] = product
      session[:user_id] = user.id
      session[:authentication_token] = user.generate_token_for(:authenticated_session)
      redirect_to post_login_path(@login_context), notice: "Logged in successfully!"
    else
      flash.now[:alert] = "Invalid email or password"
      render :new, status: :unprocessable_content
    end
  end

  def destroy
    reset_session
    redirect_to login_path, notice: "Logged out successfully!"
  end

  private

  def post_login_path(login_context)
    if login_context == "inventory"
      if merchant_memberships.any?
        session[:inventory_workspace] = "operations"
        return inventory_business_landing
      end
      if customer?
        session[:inventory_workspace] = "shopping"
        return catalog_path
      end
      session[:inventory_workspace] = "operations"
      return merchant_root_path if current_merchant_account || legacy_supplier_merchant?
      return merchant_accounts_path if merchant_memberships.any?
      return dashboard_path if can_access_back_office?
      return root_path
    end
    session[:inventory_workspace] = "shopping" if login_context == "customer"
    session[:inventory_workspace] = "operations" if login_context == "merchant"
    return suite_workspace_path(login_context) if %w[property patient].include?(login_context)
    return catalog_path if login_context == "customer"
    if login_context == "merchant"
      return inventory_business_landing if current_merchant_account
      return merchant_root_path if legacy_supplier_merchant?
      return merchant_accounts_path if merchant_memberships.any?
    end

    if login_context.blank? && ENV["APP_PRODUCT"].in?([nil, "inventory"]) && merchant_memberships.any?
      session[:inventory_workspace] = "operations"
      return inventory_business_landing
    end

    if login_context.blank? && !customer? && merchant_memberships.any? { |membership| membership.role.in?(%w[owner admin manager]) }
      session[:inventory_workspace] = "operations"
      return current_merchant_account ? merchant_root_path : merchant_accounts_path
    end
    session[:inventory_workspace] = "shopping" if login_context.blank? && customer?
    root_path
  end

  # Only selects an existing Inventory URL after the unchanged credential check.
  def inventory_business_landing
    return merchant_accounts_path unless current_merchant_account
    membership = current_account_membership(current_merchant_account)
    membership.role.in?(%w[owner admin manager]) ? merchant_root_path : helpers.inventory_store_path
  end
end
