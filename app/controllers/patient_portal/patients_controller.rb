module PatientPortal
  class PatientsController < RecordsController
    before_action -> { require_clinic_permission(:directory) }
    before_action -> { require_clinic_permission(:demographics) }, only: [:new, :create, :edit, :update]
    def index
      @patients = Patient.where(account: workspace_account).order(:name)
      if params[:scope] == "mine" && clinic_role == "physician"
        seen_ids = Consultation.where(account: workspace_account, author: current_user).select(:patient_id)
        @patients = @patients.where(id: seen_ids)
      end
      if params[:q].present?
        term = "%#{Patient.sanitize_sql_like(params[:q].strip.downcase)}%"
        @patients = @patients.where("LOWER(name) LIKE :q OR LOWER(identifier) LIKE :q OR phone LIKE :q", q: term)
      end
      @patients = @patients.offset(([params[:page].to_i, 1].max - 1) * 25).limit(25)
    end

    def show
      @patient = Patient.where(account: workspace_account).find(params[:id])
      @appointments = @patient.appointments.order(starts_at: :desc).limit(25)
      @consultations = clinic_can?(:clinical_read) ? @patient.consultations.includes(:author).order(occurred_at: :desc).limit(25) : []
    end

    private

    def record_params
      super.merge(params.require(:patient).permit(:duplicate_acknowledged, :duplicate_reason))
    end

    def load_definition
      @record_class = Patient
      @fields = { name: :text, date_of_birth: :date, phone: :text, active: :boolean }
      @collection_path = "/patient/patients"
    end
  end
end
