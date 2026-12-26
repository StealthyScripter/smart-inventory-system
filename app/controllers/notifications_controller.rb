class NotificationsController < ApplicationController
  def index
    @notifications = current_user.notifications.order(created_at: :desc)
    if helpers.merchant_workspace_navigation?
      @notifications = @notifications.unread if params[:state] == "unread"
      @notifications = @notifications.offset(([params[:page].to_i, 1].max - 1) * 25).limit(25)
    end
  end

  def update
    notification = current_user.notifications.find(params[:id])
    notification.update!(read_at: Time.current)

    redirect_to notifications_path, notice: "Notification was marked as read."
  end
end
