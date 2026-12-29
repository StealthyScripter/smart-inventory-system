module PropertyPortal
  class ActivationsController < ApplicationController
    include WebsiteAccess
    skip_before_action :require_login
    layout "property_public"
    before_action :load_invitation

    def show
    end

    def create
      if !@invitation.requires_existing_password? && (params[:password].to_s.length < 10 || params[:password] != params[:password_confirmation])
        flash.now[:alert] = "Use at least 10 characters and matching password confirmation."
        return render :show, status: :unprocessable_content
      end
      @invitation.account.with_lock do
        klass = @invitation.class
        @invitation = klass.find_by_token_for(:activation, params[:token])
        raise ActiveRecord::RecordNotFound unless @invitation && !@invitation.active? && @invitation.invited_at && website_invitation_allowed?(@invitation)
        @invitation.user.with_lock do
          @invitation = klass.find_by_token_for(:activation, params[:token])
          raise ActiveRecord::RecordNotFound unless @invitation && @invitation.account.active? && !@invitation.active? && @invitation.invited_at && website_invitation_allowed?(@invitation)
          user = @invitation.user
          if @invitation.requires_existing_password?
            unless user.authenticate(params[:current_password].to_s)
              flash.now[:alert] = "Confirm your existing account password, or use account recovery first."
              return render :show, status: :unprocessable_content
            end
          else
            user.password = params[:password]
            user.password_confirmation = params[:password_confirmation]
          end
          user.property_session_version += 1
          user.save!
          @invitation.update!(active: true, activated_at: Time.current)
          AuditLog.record!(actor: user, auditable: @invitation, action: "property_application_access_activated")
        end
      end
      reset_session
      redirect_to @invitation.is_a?(TenantAccess) ? "/property/tenant/sign_in" : "/property/sign_in", status: :see_other, notice: "Access activated. Sign in with your password."
    rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique => error
      flash.now[:alert] = "This invitation cannot be activated. Ask the Property Manager to review your access."
      render :show, status: :unprocessable_content
    end

    private

    def load_invitation
      response.headers["Cache-Control"] = "no-store"
      response.headers["Referrer-Policy"] = "same-origin"
      return head :not_found if ENV["APP_PRODUCT"].present? && ENV["APP_PRODUCT"] != "property"
      klass = { "manager" => PropertyMembership, "tenant" => TenantAccess }[params[:kind]]
      @invitation = klass&.find_by_token_for(:activation, params[:token])
      head :not_found unless @invitation && @invitation.account.active? && !@invitation.active? && @invitation.invited_at && website_invitation_allowed?(@invitation)
    end
  end
end
