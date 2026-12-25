module PatientPortal
  class MedicationRecordsController < RecordsController
    before_action -> { require_clinic_permission(:medications) }
    def index
      @medications = records.includes(:patient, :prescriber).order(updated_at: :desc)
      @medications = @medications.where(patient_id: Patient.where(account: clinic_account).find(params[:patient_id]).id) if params[:patient_id].present?
      @medications = @medications.where(status: params[:status]) if params[:status].present?
    end
    def show
      @medication = records.find(params[:id])
    end
    private
    def load_definition
      @record_class = MedicationRecord
      @fields = { patient_id: Patient, name: :text, generic_name: :text, brand_name: :text, strength: :text, dose: :text, dose_unit: :text,
        route: :text, frequency: :text, formulation: :text, indication: :text, prescriber_id: :physician, start_date: :date, end_date: :date,
        refill_date: :date, quantity_supplied: :text, days_supplied: :text, consultation_id: Consultation, treatment_plan_id: TreatmentPlan,
        status: :medication_status, patient_instructions: :optional_textarea, notes: :optional_textarea }
      @collection_path = "/patient/medication_records"
    end
    def record_params
      super.merge(change_actor: current_user, change_reason: params.dig(:medication_record, :change_reason)).tap do |data|
        data[:recorder] = current_user if action_name == "create"
      end
    end
  end
end
