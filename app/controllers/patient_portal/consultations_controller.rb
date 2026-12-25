module PatientPortal
  class ConsultationsController < RecordsController
    before_action -> { require_clinic_permission(:encounters) }

    def index
      @records = records.includes(:patient, :author).order(occurred_at: :desc).offset((helpers.page_number - 1) * 25).limit(25)
    end

    private

    def load_definition
      @record_class = Consultation
      @fields = { patient_id: Patient, appointment_id: Appointment, occurred_at: :datetime, started_at: :optional_datetime,
        completed_at: :optional_datetime, status: :encounter_status, notes: :textarea,
        subjective: :optional_textarea, objective: :optional_textarea, assessment: :optional_textarea, plan_notes: :optional_textarea,
        previous_id: :hidden, correction_reason: :text }
      @collection_path = "/patient/consultations"
    end

    def record_params
      data = super
      records.current.find(data[:previous_id]) if data[:previous_id].present?
      data
    end

    def after_patient_save
      return unless @record.appointment && @record.status == "completed"
      appointment = @record.appointment
      return if appointment.status == "completed"
      appointment.update!(status: "completed")
      AuditLog.record!(actor: current_user, auditable: appointment, action: "appointment_consultation_completed")
    end
  end
end
