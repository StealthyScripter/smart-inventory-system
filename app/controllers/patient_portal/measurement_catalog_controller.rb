module PatientPortal
  class MeasurementCatalogController < BaseController
    before_action do
      head :forbidden unless clinic_can?(:observations) || clinic_can?(:vital_signs)
    end
    def index
      @types = clinic_can?(:observations) ? PatientMeasurements.types : PatientMeasurements::VITAL_TYPES
    end
  end
end
