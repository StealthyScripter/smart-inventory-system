module PatientPortal
  class ReceptionController < BaseController
    before_action -> { require_clinic_permission(:appointments) }
    def index
      @appointments = Appointment.where(account: clinic_account).where(starts_at: Time.current.beginning_of_day..Time.current.end_of_day).includes(:patient, :physician).order(:starts_at)
      @waiting = Appointment.where(account: clinic_account, status: %w[checked_in in_triage ready]).includes(:patient, :physician).order(:checked_in_at, :id)
    end
  end
end
