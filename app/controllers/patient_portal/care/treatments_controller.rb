module PatientPortal
  module Care
    class TreatmentsController < BaseController
      def index
        @plans = care_patient.treatment_plans.includes(:treatment_goals, :treatment_activities).select(&:released_to_patient?)
        @medications = care_patient.medication_records.select(&:released_to_patient?)
      end
      def create
        plan = care_patient.treatment_plans.find(params[:treatment_plan_id])
        feedback = plan.treatment_feedbacks.new(account: care_access.account, patient: care_patient, author: current_user, body: params[:body])
        if feedback.save
          redirect_to patient_care_treatments_path, notice: "Feedback sent to your clinic.", status: :see_other
        else
          redirect_to patient_care_treatments_path, alert: feedback.errors.full_messages.join(". "), status: :see_other
        end
      end
    end
  end
end
