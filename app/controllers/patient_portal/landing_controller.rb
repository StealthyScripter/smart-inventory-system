module PatientPortal
  class LandingController < ApplicationController
    skip_before_action :require_login
    layout "patient_public"
    def index
    end
  end
end
