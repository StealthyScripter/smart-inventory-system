module PatientPortal
  class RegistrationsController < ApplicationController
    skip_before_action :require_login
    layout "patient_public"
    before_action do
      head :not_found if ENV["APP_PRODUCT"].present? && ENV["APP_PRODUCT"] != "patient"
    end

    def new
      @user = User.new
    end

    def create
      @user = User.new(params.require(:user).permit(:first_name, :last_name, :email, :password, :password_confirmation).merge(role: "guest"))
      @user.email = @user.email.to_s.strip.downcase
      @user.errors.add(:email, "must be valid") unless @user.email.match?(URI::MailTo::EMAIL_REGEXP)
      @user.errors.add(:email, "already has an account") if User.where("LOWER(email) = ?", @user.email).exists?
      @user.errors.add(:password, "must contain at least 10 characters") if @user.password.to_s.length < 10
      return render :new, status: :unprocessable_content if @user.errors.any?
      User.transaction do
        @user.save!
        account = Account.create!(creator: @user, name: params.require(:clinic_name), account_type: "enterprise_merchant", currency: params[:currency].presence || "USD")
        membership = ClinicMembership.create!(account: account, user: @user, roles: ["administrator"], activated_at: Time.current)
        AuditLog.record!(actor: @user, auditable: membership, action: "clinic_registered")
        reset_session
        session[:user_id] = @user.id
        session[:authentication_token] = @user.generate_token_for(:authenticated_session)
        session[:suite_product] = "patient"
        session[:patient_session_version] = @user.patient_session_version
        session[:clinic_membership_id] = membership.id
        session[:clinic_role] = "administrator"
      end
      redirect_to "/patient", status: :see_other, notice: "Practice created. Invite authorized clinical staff before recording care."
    rescue ActiveRecord::RecordInvalid => error
      @user.errors.add(:base, error.record.errors.full_messages.to_sentence) unless error.record == @user
      render :new, status: :unprocessable_content
    end
  end
end
