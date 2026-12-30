class ApplicationController < ActionController::Base
  allow_browser versions: :modern

  include Authorization
  include InventoryWorkspaceAccess

  before_action :require_login
  helper_method :suite_product, :current_user, :logged_in?, :current_account_membership,
                :current_customer_account, :current_merchant_account

  private

  def suite_product
    context = params[:login_context].presence || session[:suite_product] || ENV["APP_PRODUCT"]
    context if %w[inventory property patient].include?(context)
  end

  def suite_workspace_path(product)
    { "inventory" => "/merchant", "property" => "/property/properties", "patient" => "/patient/patients" }.fetch(product)
  end

  def current_user
    return unless session[:user_id] && session[:authentication_token]

    @current_user ||= User.find_by_token_for(:authenticated_session, session[:authentication_token]).then do |user|
      user if user&.id == session[:user_id]
    end
  end

  def logged_in?
    current_user.present?
  end

  def current_account_membership(account = nil)
    return unless current_user

    if account
      current_user.account_memberships.active.find_by(account: account)
    else
      current_merchant_membership || current_customer_membership
    end
  end

  def current_customer_account
    @current_customer_account ||= current_customer_membership&.account
  end

  def current_merchant_account
    @current_merchant_account ||= current_merchant_membership&.account
  end

  def require_login
    unless logged_in?
      flash[:alert] = "You must be logged in"
      redirect_to login_path
    end
  end

  def current_customer_membership
    @current_customer_membership ||= current_user&.account_memberships&.active
                                          &.joins(:account)
                                          &.merge(Account.active.customers)
                                          &.includes(:account)
                                          &.first
  end

  def merchant_memberships
    @merchant_memberships ||= current_user.account_memberships.active
      .joins(account: :merchant_profile).merge(Account.active.merchants)
      .where.not(merchant_profiles: { supplier_id: nil })
      .includes(account: :merchant_profile).order("accounts.name", :id).to_a
  end

  def current_merchant_membership
    return unless current_user

    # Never silently move an existing session to a different business after revocation.
    if session[:merchant_account_id].nil? && merchant_memberships.one?
      session[:merchant_account_id] = merchant_memberships.first.account_id
    end
    merchant_memberships.find { |membership| membership.account_id == session[:merchant_account_id] }
  end
end
