module PatientPortal
  class BaseController < ApplicationController
    include ClinicAccess
    layout "patient"
    before_action :require_clinic_access
  end
end
