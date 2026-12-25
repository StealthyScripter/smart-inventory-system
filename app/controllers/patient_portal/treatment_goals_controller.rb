module PatientPortal
  class TreatmentGoalsController < BaseController
    before_action -> { require_clinic_permission(:plans) }
    def create
      plan = TreatmentPlan.where(account: clinic_account).find(params[:treatment_plan_id])
      goal = plan.treatment_goals.new(goal_params.merge(account: clinic_account, patient: plan.patient, change_actor: current_user))
      persist(goal, plan)
    end
    def update
      goal = TreatmentGoal.where(account: clinic_account).find(params[:id])
      goal.assign_attributes(goal_params.merge(change_actor: current_user))
      persist(goal, goal.treatment_plan)
    end
    private
    def goal_params
      params.require(:treatment_goal).permit(:description, :baseline_observation_id, :measurement_type, :baseline_value, :target_value, :target_minimum,
        :target_maximum, :unit, :direction, :start_date, :target_date, :status, :review_notes, :lock_version, :change_reason)
    end
    def persist(goal, plan)
      if goal.save
        redirect_to patient_treatment_plan_path(plan), notice: "Goal saved with history.", status: :see_other
      else
        redirect_to patient_treatment_plan_path(plan), alert: goal.errors.full_messages.join(". "), status: :see_other
      end
    rescue ActiveRecord::StaleObjectError
      redirect_to patient_treatment_plan_path(plan), alert: "Goal changed; reload before editing.", status: :see_other
    end
  end
end
