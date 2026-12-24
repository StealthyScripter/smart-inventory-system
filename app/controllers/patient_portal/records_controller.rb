module PatientPortal
  class RecordsController < Workspace::RecordsController
    layout "patient"
    before_action { response.headers["Cache-Control"] = "no-store" }

    def new
      @record = records.new
      if @fields[:patient_id] && params[:patient_id].present?
        @record.patient = Patient.where(account: workspace_account).find(params[:patient_id])
      end
      render "workspace/records/form"
    end

    private

    def require_login
      redirect_to "/patient/sign_in" unless logged_in?
    end

    def save_record
      @record.class.transaction do
        super
        if @record.persisted? && @record.previous_changes.any? && @record.errors.empty?
          AuditLog.record!(actor: current_user, auditable: @record,
            action: @record.previously_new_record? ? "patient_domain_created" : "patient_domain_updated",
            details: { changes: @record.previous_changes })
        end
      end
    end
  end
end
