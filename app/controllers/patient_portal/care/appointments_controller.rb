module PatientPortal
  module Care
    class AppointmentsController < BaseController
      def index
        @appointments = care_patient.appointments.order(starts_at: :desc).offset(([params[:page].to_i, 1].max - 1) * 25).limit(25)
      end
      def create
        requested_at = Time.zone.parse(params[:starts_at].to_s) rescue nil
        unless requested_at && requested_at > Time.current
          return redirect_to patient_care_appointments_path, alert: "Choose a future appointment time.", status: :see_other
        end
        appointment = care_patient.appointments.new(account: care_access.account, requested_by: current_user,
          starts_at: requested_at, practitioner: "Awaiting clinic assignment", status: "requested")
        appointment.transaction do
          appointment.save!
          AuditLog.record!(actor: current_user, auditable: appointment, action: "patient_appointment_requested", details: { patient_id: care_patient.id, requested_at: requested_at })
        end
        redirect_to patient_care_appointments_path, notice: "Request sent. Your clinic will confirm the appointment.", status: :see_other
      end
    end
  end
end
