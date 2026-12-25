module Customer
  class ProfilesController < BaseController
    def edit
      @user = current_user
    end

    def update
      @user = current_user
      data = params.require(:user).permit(:first_name, :last_name, :email)
      email_changed = data.key?(:email) && data[:email] != @user.email
      if email_changed && !@user.authenticate(params[:current_password].to_s)
        @user.errors.add(:email, "requires your current password to change")
        return render :edit, status: :unprocessable_content
      end
      @user.assign_attributes(data)
      unless @user.email.to_s.match?(URI::MailTo::EMAIL_REGEXP)
        @user.errors.add(:email, "must be a valid email address")
        return render :edit, status: :unprocessable_content
      end
      User.transaction do
        if @user.save
          AuditLog.record!(actor: @user, auditable: @user, action: "customer_profile_updated", details: { changes: @user.previous_changes })
          redirect_to customer_profile_path, notice: "Account details updated.", status: :see_other
        else
          render :edit, status: :unprocessable_content
        end
      end
    end

    def show
      @orders_count = current_user.orders.count
      @orders = current_user.orders.order(created_at: :desc).limit(5)
      @bookings = current_user.service_bookings.includes(:supplier, :service_listings).order(created_at: :desc).limit(5)
      @bookings_count = ServiceBooking.where(user: current_user).count
      @unread_notifications_count = current_user.notifications.unread.count
      @unread_notifications = current_user.notifications.unread.count
      @conversations = current_user.customer_conversations.order(updated_at: :desc).limit(5)
      @customer_account = current_customer_account
    end
  end
end
