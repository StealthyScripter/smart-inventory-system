module PatientPortal
  class DashboardController < BaseController
    def index
      @patient_count = Patient.where(account: workspace_account).count
      @consultation_count = Consultation.where(account: workspace_account).count
      @appointments = Appointment.where(account: workspace_account, status: "scheduled")
        .where(starts_at: Time.current.beginning_of_day..).includes(:patient).order(:starts_at).limit(20)
    end
  end
end
