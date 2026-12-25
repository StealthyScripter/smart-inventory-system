module PatientPortal
  module Care
    class IdentitiesController < BaseController
      skip_before_action :require_patient_identity
      layout "patient_public"
      before_action do
        response.headers["Cache-Control"] = "no-store"
        return head :not_found if ENV["APP_PRODUCT"].present? && ENV["APP_PRODUCT"] != "patient"
        redirect_to "/patient/portal/sign_in" unless session[:patient_session_version] == current_user.patient_session_version
      end

      def show
        @accesses = care_accesses
      end

      def update
        access = care_accesses.find(params[:access_id])
        session[:patient_access_id] = access.id
        redirect_to "/patient/portal", status: :see_other
      end
    end
  end
end
