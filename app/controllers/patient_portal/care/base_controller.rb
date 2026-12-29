module PatientPortal
  module Care
    class BaseController < ApplicationController
      include ApplicationLocalTime
      layout "patient_care"
      before_action :require_patient_identity
      helper_method :care_patient, :care_access

      private

      def care_accesses
        scope = current_user.patient_accesses.active.joins(:account).merge(Account.active).includes(:patient, :account)
        bound_account = request.env["smart_suite.website"]&.[]("account_id")
        bound_account ? scope.where(account_id: bound_account) : scope
      end

      def care_access
        if session[:patient_access_id].nil? && care_accesses.count == 1
          session[:patient_access_id] = care_accesses.first.id
        end
        @care_access ||= care_accesses.find_by(id: session[:patient_access_id])
      end

      def care_patient
        care_access&.patient
      end

      def require_login
        redirect_to "/patient/portal/sign_in" unless logged_in?
      end

      def require_patient_identity
        response.headers["Cache-Control"] = "no-store"
        response.headers["Referrer-Policy"] = "same-origin"
        return head :not_found if ENV["APP_PRODUCT"].present? && ENV["APP_PRODUCT"] != "patient"
        return redirect_to "/patient/portal/sign_in" unless session[:patient_session_version] == current_user.patient_session_version
        return redirect_to "/patient/portal/identity" if session[:patient_access_id].nil? && care_accesses.count > 1
        head :forbidden unless care_patient
      end
    end
  end
end
