module PatientPortal
  class LandingController < ApplicationController
    skip_before_action :require_login
    layout "suite_public"
    def index
    end
  end
end
