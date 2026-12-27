module PatientPortal
  class DashboardController < BaseController
    def index
      @patient_count = Patient.where(account: clinic_account).count
      @consultation_count = Consultation.where(account: clinic_account).current.count if clinic_can?(:clinical_read) || clinic_can?(:analytics)
      @appointments = Appointment.where(account: clinic_account).where(starts_at: Time.current.beginning_of_day..).where.not(status: %w[completed cancelled no_show]).includes(:patient).order(:starts_at)
      @appointments = @appointments.where(physician_id: current_user.id) if clinic_role == "physician"
      @appointments = @appointments.limit(20)
      all_appointments = Appointment.where(account: clinic_account)
      visits = Consultation.where(account: clinic_account).current
      if clinic_role == "physician"
        all_appointments = all_appointments.where(physician_id: current_user.id)
        visits = visits.where(author: current_user)
      end
      @workspace_cards = { "Today's appointments" => all_appointments.where(starts_at: Time.current.all_day).count,
        "Checked in" => all_appointments.where(starts_at: Time.current.all_day, status: %w[checked_in in_triage ready]).count,
        "Completed visits" => all_appointments.where(starts_at: Time.current.all_day, status: "completed").count }
      @dashboard_cards = if clinic_role == "physician"
        { "Today's appointments" => all_appointments.where(starts_at: Time.current.all_day).count,
          "Draft encounters" => visits.where(status: "draft").count,
          "Patient reports awaiting review" => PatientObservation.where(account: clinic_account, patient_reported: true).current.where.not(id: ObservationReview.select(:patient_observation_id)).count,
          "Active treatment plans" => TreatmentPlan.where(account: clinic_account, physician: current_user, status: "active").count }
      else
        { "Registered patients" => @patient_count, "Today's appointments" => all_appointments.where(starts_at: Time.current.all_day).count,
          "Waiting patients" => all_appointments.where(status: %w[checked_in in_triage ready]).count,
          "Upcoming appointments" => all_appointments.where(starts_at: Time.current..).where.not(status: %w[cancelled completed no_show]).count }
      end
      @visit_months = visits.where(status: "completed", occurred_at: 6.months.ago.beginning_of_month..).group_by { |v| v.occurred_at.strftime("%Y-%m") }.transform_values(&:size) if clinic_can?(:clinical_read)
      @appointment_statuses = all_appointments.where(starts_at: Date.current.beginning_of_month.beginning_of_day..Date.current.end_of_day).group(:status).count
      @reports = PatientObservation.where(account: clinic_account, patient_reported: true).current.where.not(id: ObservationReview.select(:patient_observation_id)).includes(:patient).order(:created_at).limit(10) if clinic_can?(:observations)
    end
  end
end
