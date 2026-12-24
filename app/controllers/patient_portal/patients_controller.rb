module PatientPortal
  class PatientsController < Workspace::RecordsController
    private

    def load_definition
      @record_class = Patient
      @fields = { name: :text, date_of_birth: :date, phone: :text }
      @collection_path = "/patient/patients"
    end
  end
end
