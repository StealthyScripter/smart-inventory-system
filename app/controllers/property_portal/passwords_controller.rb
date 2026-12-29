module PropertyPortal
  class PasswordsController < ApplicationController
    include WebsiteAccess
    skip_before_action :require_login
    layout "property_public"
    before_action do
      response.headers["Cache-Control"] = "no-store"
      response.headers["Referrer-Policy"] = "same-origin"
      head :not_found if ENV["APP_PRODUCT"].present? && ENV["APP_PRODUCT"] != "property"
    end

    def new
    end

    def create
      user = User.find_by("LOWER(email) = ?", params[:email].to_s.strip.downcase)
      if user && website_password_allowed?(user, product: "property") && (user.property_memberships.active.joins(:account).merge(Account.active).exists? || user.tenant_accesses.active.joins(:account).merge(Account.active).exists?)
        begin
          PropertyAccessMailer.with(user: user, reset_url: "#{request.base_url}/property/password/edit?token=#{ERB::Util.url_encode(user.generate_token_for(:property_password_reset))}").password_reset.deliver_now
        rescue StandardError => error
          Rails.logger.warn("Property password recovery delivery failed (#{error.class.name})")
        end
      end
      redirect_to "/property/password/new", status: :see_other, notice: "If the account has active property access, password recovery instructions have been sent."
    end

    def edit
      @user = User.find_by_token_for(:property_password_reset, params[:token])
      head :not_found unless @user && website_password_allowed?(@user, product: "property")
    end

    def update
      @user = User.find_by_token_for(:property_password_reset, params[:token])
      return head :not_found unless @user && website_password_allowed?(@user, product: "property") && (@user.property_memberships.active.exists? || @user.tenant_accesses.active.exists?)
      if params[:password].to_s.length < 10 || params[:password] != params[:password_confirmation]
        flash.now[:alert] = "Use at least 10 characters and matching confirmation."
        return render :edit, status: :unprocessable_content
      end
      @user.with_lock do
        fresh = User.find_by_token_for(:property_password_reset, params[:token])
        raise ActiveRecord::RecordNotFound unless fresh && fresh.id == @user.id && website_password_allowed?(fresh, product: "property")
        @user.update!(password: params[:password], password_confirmation: params[:password_confirmation], property_session_version: @user.property_session_version + 1)
        AuditLog.record!(actor: @user, auditable: @user, action: "property_application_password_reset")
      end
      reset_session
      redirect_to "/property/sign_in", status: :see_other, notice: "Password changed. Previous property sessions are no longer valid."
    end
  end
end
