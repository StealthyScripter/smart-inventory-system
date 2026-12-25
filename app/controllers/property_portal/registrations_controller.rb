module PropertyPortal
  class RegistrationsController < ApplicationController
    include PropertyAccess
    skip_before_action :require_login
    layout "property_public"
    before_action :property_product_allowed
    def new
      @user = User.new
    end
    def create
      @user = User.new(params.require(:user).permit(:first_name, :last_name, :email, :password, :password_confirmation).merge(role: "guest"))
      @user.email = @user.email.to_s.strip.downcase
      @user.errors.add(:email, "must be valid") unless @user.email.match?(URI::MailTo::EMAIL_REGEXP)
      @user.errors.add(:email, "already has an account; sign in instead") if User.where("LOWER(email) = ?", @user.email).exists?
      @user.errors.add(:password, "must have at least 10 characters") if @user.password.to_s.length < 10
      return render :new, status: :unprocessable_content if @user.errors.any?
      User.transaction do
        @user.save!
        account = Account.create!(creator: @user, name: params[:workspace_name].presence || params.dig(:merchant, :shop_name),
          account_type: "enterprise_merchant", currency: params[:currency].presence || params.dig(:merchant, :currency).presence || "USD")
        grant = PropertyMembership.create!(account: account, user: @user, activated_at: Time.current)
        AuditLog.record!(actor: @user, auditable: grant, action: "property_workspace_registered")
        reset_session
        session[:user_id] = @user.id
        session[:authentication_token] = @user.generate_token_for(:authenticated_session)
        session[:suite_product] = "property"
        session[:property_session_version] = @user.property_session_version
        session[:property_workspace_kind] = "manager"
        session[:property_workspace_id] = grant.id
      end
      redirect_to "/property/properties", status: :see_other, notice: "Property workspace created."
    rescue ActiveRecord::RecordInvalid => error
      @user.errors.add(:base, error.record.errors.full_messages.join(". "))
      render :new, status: :unprocessable_content
    end
  end
end
