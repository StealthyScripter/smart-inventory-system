module PatientPortal
  class DashboardController < BaseController
    def index
      @patient_count = Patient.where(account: clinic_account).count
      @consultation_count = Consultation.where(account: clinic_account).current.count if clinic_can?(:clinical_read) || clinic_can?(:analytics)
      @appointments = Appointment.where(account: clinic_account).where(starts_at: Time.current.beginning_of_day..).where.not(status: %w[completed cancelled no_show]).includes(:patient).order(:starts_at)
      @appointments = @appointments.where(physician_id: current_user.id) if clinic_role == "physician"
      @appointments = @appointments.limit(20)
    end
  end
end
