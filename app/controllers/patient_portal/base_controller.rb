module PatientPortal
  class BaseController < Workspace::BaseController
    layout "patient"
    before_action :protect_patient_response

    private

    def require_login
      redirect_to "/patient/sign_in" unless logged_in?
    end

    def protect_patient_response
      response.headers["Cache-Control"] = "no-store"
    end
  end
end
