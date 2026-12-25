module PatientPortal
  class WorkspacesController < ApplicationController
    include ClinicAccess
    layout "patient_public"
    before_action do
      response.headers["Cache-Control"] = "no-store"
      return head :not_found if ENV["APP_PRODUCT"].present? && ENV["APP_PRODUCT"] != "patient"
      redirect_to "/patient/sign_in" unless session[:patient_session_version] == current_user.patient_session_version
    end

    def show
      @memberships = clinic_memberships
      @portal_access = current_user.patient_accesses.active.joins(:account).merge(Account.active).exists?
    end

    def update
      membership = clinic_memberships.find { |entry| entry.id.to_s == params[:membership_id] }
      return head :forbidden unless membership && membership.roles.include?(params[:role])
      session[:clinic_membership_id] = membership.id
      session[:clinic_role] = params[:role]
      redirect_to "/patient", status: :see_other
    end
  end
end
