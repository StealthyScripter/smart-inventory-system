module PatientPortal
  class ConsultationsController < Workspace::RecordsController
    private

    def load_definition
      @record_class = Consultation
      @fields = { patient_id: Patient, occurred_at: :datetime, notes: :textarea }
      @collection_path = "/patient/consultations"
    end
  end
end
