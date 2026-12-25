module PatientPortal
  class ClinicServicesController < RecordsController
    before_action -> { require_clinic_permission(:billing) }
    def index
      @services = records.order(:name)
    end
    private
    def load_definition
      @record_class = ClinicService
      @fields = { identifier: :text, name: :text, category: :text, description: :optional_textarea, price: :text,
        currency: :currency, effective_date: :date, active: :boolean, billing_code: :text }
      @collection_path = "/patient/clinic_services"
    end
  end
end
