module InventoryWorkspaceAccess
  extend ActiveSupport::Concern
  included do
    before_action :restrict_inventory_terminal_access
  end

  private

  def restrict_inventory_terminal_access
    return if ENV["APP_PRODUCT"].in?(%w[property patient])
    # Authentication can replace an existing browser identity. Never memoize
    # its previous user/account before SessionsController resets that session.
    return if controller_path == "sessions"
    # These are Inventory account grants, never Property or Clinic grants.
    return if request.path.match?(%r{\A/(?:property|patient)(?:/|\z)}) || self.class.name.start_with?("Workspace::", "SuiteWebsites")
    if inventory_personal_shopping?
      if controller_path == "conversations"
        return head :forbidden unless Conversation.where(customer: current_user).exists?(id: params[:id])
      end
      return if controller_path.start_with?("customer/") || controller_path.in?(%w[home catalog search merchants services carts checkouts conversations notifications reviews payments service_bookings inventory_help])
    end
    if current_user && current_merchant_account.nil? && merchant_memberships.any? && merchant_memberships.all? { |member| member.role.in?(%w[cashier employee]) }
      return if controller_path.in?(%w[sessions merchant/accounts])
      return redirect_to merchant_accounts_path if request.get? && controller_path.in?(%w[home merchant/dashboard])
      return head :forbidden
    end
    membership = current_account_membership(current_merchant_account) if current_user
    return unless membership&.role.in?(%w[cashier employee])
    return if controller_path == "sessions"
    return if controller_path == "merchant/accounts"
    allowed = %w[merchant/sales merchant/tills]
    if membership.role == "employee"
      allowed += %w[merchant/profiles merchant/conversations conversations notifications inventory_help]
      return if controller_path == "merchant/orders" && action_name == "index"
      return if controller_path == "merchant/inventory" && action_name == "index"
    end
    if membership.role == "employee" && controller_path == "conversations"
      return head :forbidden unless Conversation.where(customer: current_user).exists?(id: params[:id])
    end
    return if allowed.include?(controller_path)
    return redirect_to merchant_sales_path if controller_path.in?(%w[merchant/dashboard home]) && action_name == "index"
    head :forbidden
  end

  def inventory_modal_request?
    request.get? && request.headers["Turbo-Frame"] == "inventory-modal-form" && !suite_product.in?(%w[property patient])
  end

  def inventory_personal_shopping?
    ENV["APP_PRODUCT"].in?([nil, "inventory"]) && session[:inventory_workspace] == "shopping" && customer?
  end
end
