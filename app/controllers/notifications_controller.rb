class NotificationsController < ApplicationController
  layout -> { suite_product.in?(%w[property patient]) ? "application" : helpers.merchant_workspace_navigation? ? "inventory_business" : customer? ? "inventory_marketplace" : "application" }
  def index
    @notifications = inventory_notification_scope.order(created_at: :desc)
    if helpers.merchant_workspace_navigation?
      @notifications = @notifications.unread if params[:state] == "unread"
      @notifications = @notifications.offset(([params[:page].to_i, 1].max - 1) * 25).limit(25)
    end
  end

  def update
    notification = inventory_notification_scope.find(params[:id])
    notification.update!(read_at: Time.current)

    redirect_to notifications_path, notice: "Notification was marked as read."
  end

  private

  def inventory_notification_scope
    scope = current_user.notifications
    return scope unless ENV["APP_PRODUCT"].in?([nil, "inventory"])
    membership = current_account_membership(current_merchant_account)
    limited = membership&.role.in?(%w[employee cashier])
    dual_customer = inventory_personal_shopping? && (merchant_memberships.any? || current_user.supplier_users.exists?)
    return scope unless limited || dual_customer

    # Legacy supplier alerts have no conversation reference. Do not guess that
    # their bodies are safe for an Employee or a Customer shopping workspace.
    types = %w[order.fulfillment booking.cancelled booking.confirmed booking.completed]
    types += %w[order.created order.updated inventory.low_stock] if limited && !inventory_personal_shopping?
    scope.where(event_type: types)
  end
end
