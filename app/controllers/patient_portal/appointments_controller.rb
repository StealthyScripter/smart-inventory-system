module PatientPortal
  class AppointmentsController < Workspace::RecordsController
    private

    def load_definition
      @record_class = Appointment
      @fields = { patient_id: Patient, starts_at: :datetime, practitioner: :text, status: :status }
      @collection_path = "/patient/appointments"
    end
  end
end
