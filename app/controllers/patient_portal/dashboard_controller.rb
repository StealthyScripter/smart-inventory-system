module PatientPortal
  class DashboardController < BaseController
    def index
      if clinic_role != "physician" && clinic_can?(:appointments)
        return redirect_to patient_appointments_path, status: :see_other
      end
      @appointments = Appointment.where(account: clinic_account, starts_at: Time.current.all_day).includes(:patient, :physician).order(:starts_at)
      @appointments = @appointments.where(physician: current_user) if clinic_role == "physician"
      @appointments = @appointments.limit(20)
      if clinic_role == "physician"
        patient_ids = Appointment.where(account: clinic_account, physician: current_user).select(:patient_id)
        @reports = PatientObservation.where(account: clinic_account, patient_id: patient_ids, patient_reported: true).current
          .where.not(id: ObservationReview.select(:patient_observation_id)).includes(:patient).order(:created_at).limit(5)
      end
    end
  end
end
