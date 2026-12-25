module PatientPortal
  class IntakesController < BaseController
    before_action -> { require_clinic_permission(:intake) }
    def create
      appointment = Appointment.where(account: clinic_account).find(params[:appointment_id])
      intake = PatientIntake.new(params.require(:patient_intake).permit(:chief_complaint, :symptoms, :arrival_notes).merge(
        appointment: appointment, patient: appointment.patient, account: clinic_account, recorder: current_user,
        recorded_at: Time.current, intake_type: clinic_role == "triage" ? "triage" : "reception"))
      if intake.save
        AuditLog.record!(actor: current_user, auditable: intake, action: "patient_intake_recorded")
        redirect_to "/patient/reception", notice: "Intake recorded.", status: :see_other
      else
        redirect_to "/patient/reception", alert: intake.errors.full_messages.to_sentence, status: :see_other
      end
    end
  end
end
