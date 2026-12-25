module PatientPortal
  class TreatmentPlansController < RecordsController
    before_action -> { require_clinic_permission(:plans) }
    def index
      @plans = records.includes(:patient, :physician).order(updated_at: :desc)
      @plans = @plans.where(patient_id: Patient.where(account: clinic_account).find(params[:patient_id]).id) if params[:patient_id].present?
      @plans = @plans.where(status: params[:status]) if params[:status].present?
    end
    def show
      @plan = records.find(params[:id])
    end

    private
    def load_definition
      @record_class = TreatmentPlan
      @fields = { patient_id: Patient, title: :text, documented_condition: :text, physician_id: :physician, consultation_id: Consultation,
        description: :optional_textarea, start_date: :date, review_date: :date, end_date: :date, status: :plan_status,
        clinical_notes: :optional_textarea, patient_instructions: :optional_textarea }
      @collection_path = "/patient/treatment_plans"
    end
    def record_params
      super.merge(change_actor: current_user, change_reason: params.dig(:treatment_plan, :change_reason)).tap do |data|
        data[:author] = current_user if action_name == "create"
      end
    end
  end
end
