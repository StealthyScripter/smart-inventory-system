module PatientPortal
  class ReportsController < BaseController
    before_action do
      head :forbidden unless clinic_role.in?(%w[physician administrator])
    end

    def index
      @all_dates = params[:period] == "all"
      appointments = Appointment.where(account: clinic_account)
      appointments = appointments.where(physician: current_user) if clinic_role == "physician"
      period = @all_dates ? appointments : appointments.where(starts_at: Time.current.all_day)
      @cards = { (@all_dates ? "Appointments" : "Today's appointments") => period.count,
        "Checked in" => period.where(status: "checked_in").count,
        "Completed visits" => period.where(status: "completed").count }
      @statuses = period.group(:status).count
      return unless clinic_role == "physician"

      visits = Consultation.where(account: clinic_account, author: current_user).current.where(status: "completed")
      # There is no patient-level assigned-provider field. Use only the actor's
      # recorded appointments and consultations within this active organization.
      patient_ids = appointments.pluck(:patient_id) | visits.pluck(:patient_id)
      @patients = Patient.where(account: clinic_account, id: patient_ids).order(:name).offset((helpers.page_number - 1) * 25).limit(25)
      @visit_counts = visits.where(patient: @patients).group(:patient_id).count
      @latest_visits = visits.where(patient: @patients).group(:patient_id).maximum(:occurred_at)
      @latest_measurements = PatientObservation.where(account: clinic_account, patient: @patients,
        measurement_type: %w[systolic_bp diastolic_bp weight]).current.calculable.order(observed_at: :desc, id: :desc)
        .group_by(&:patient_id).transform_values { |rows| rows.group_by(&:measurement_type).transform_values(&:first) }
      @awaiting_review = PatientObservation.where(account: clinic_account, patient: @patients, measurement_type: PatientFlowsheet::LAB_TYPES).current
        .where.not(id: ObservationReview.latest.where(status: "verified").select(:patient_observation_id)).group(:patient_id).count
    end
  end
end
