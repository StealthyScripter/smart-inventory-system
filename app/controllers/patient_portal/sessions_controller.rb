module PatientPortal
  class SessionsController < ApplicationController
    skip_before_action :require_login
    layout "patient_public"
    before_action :patient_entry_allowed

    def new
    end

    def create
      user = User.find_by("LOWER(email) = ?", params[:email].to_s.strip.downcase)
      if user&.authenticate(params[:password])
        reset_session
        session[:user_id] = user.id
        session[:authentication_token] = user.generate_token_for(:authenticated_session)
        session[:suite_product] = "patient"
        session[:patient_session_version] = user.patient_session_version
        destination = request.path.include?("/portal/") ? "/patient/portal" : "/patient"
        redirect_to destination, status: :see_other
      else
        flash.now[:alert] = "Invalid email or password"
        render :new, status: :unprocessable_content
      end
    end

    def destroy
      portal = request.path.include?("/portal/")
      reset_session
      redirect_to portal ? "/patient/portal/sign_in" : "/patient/sign_in", status: :see_other
    end

    private

    def patient_entry_allowed
      response.headers["Cache-Control"] = "no-store"
      response.headers["Referrer-Policy"] = "same-origin"
      head :not_found if ENV["APP_PRODUCT"].present? && ENV["APP_PRODUCT"] != "patient"
    end
  end
end
