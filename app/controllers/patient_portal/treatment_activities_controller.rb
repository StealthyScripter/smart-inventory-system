module PatientPortal
  class TreatmentActivitiesController < BaseController
    before_action -> { require_clinic_permission(:plans) }
    def create
      plan = TreatmentPlan.where(account: clinic_account).find(params[:treatment_plan_id])
      activity = plan.treatment_activities.new(activity_params.merge(account: clinic_account, patient: plan.patient, change_actor: current_user))
      persist(activity, plan)
    end
    def update
      activity = TreatmentActivity.where(account: clinic_account).find(params[:id])
      activity.assign_attributes(activity_params.merge(change_actor: current_user))
      persist(activity, activity.treatment_plan)
    end
    private
    def activity_params
      params.require(:treatment_activity).permit(:activity_type, :description, :due_date, :status, :patient_instructions, :outcome_notes,
        :medication_record_id, :appointment_id, :assignee_id, :lock_version, :change_reason)
    end
    def persist(activity, plan)
      if activity.save
        redirect_to patient_treatment_plan_path(plan), notice: "Activity saved with history.", status: :see_other
      else
        redirect_to patient_treatment_plan_path(plan), alert: activity.errors.full_messages.join(". "), status: :see_other
      end
    rescue ActiveRecord::StaleObjectError
      redirect_to patient_treatment_plan_path(plan), alert: "Activity changed; reload before editing.", status: :see_other
    end
  end
end
