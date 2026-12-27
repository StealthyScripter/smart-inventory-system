module PatientPortal
  class RecordsController < Workspace::RecordsController
    include ClinicAccess
    layout "patient"
    before_action { response.headers["Cache-Control"] = "no-store" }

    def new
      @record = records.new
      @record.patient = Patient.where(account: clinic_account).find(params[:patient_id]) if @fields[:patient_id] && params[:patient_id].present?
      if @record.is_a?(Consultation) && params[:appointment_id].present?
        @record.appointment = Appointment.where(account: clinic_account).find(params[:appointment_id])
        @record.patient = @record.appointment.patient
      end
      if @record.is_a?(Consultation) && params[:previous_id].present?
        original = records.current.find(params[:previous_id])
        @record.assign_attributes(original.attributes.slice("patient_id", "appointment_id", "occurred_at", "started_at", "notes", "subjective", "objective", "assessment", "plan_notes", "status"))
        @record.previous = original
      end
      render "patient_portal/records/form"
    end

    def edit
      @record = records.find(params[:id])
      render "patient_portal/records/form"
    end

    private

    def record_params
      super.tap do |data|
        next unless action_name == "update"

        @record.class.readonly_attributes.each do |attribute|
          next unless data.key?(attribute)

          submitted = @record.class.type_for_attribute(attribute).cast(data[attribute])
          raise ActionController::BadRequest, "Recorded identity cannot be changed" unless submitted == @record.public_send(attribute)

          data.delete(attribute)
        end
      end
    end

    def save_record
      @record.class.transaction do
        if @record.save
          after_patient_save
          AuditLog.record!(actor: current_user, auditable: @record,
            action: @record.previously_new_record? ? "patient_domain_created" : "patient_domain_updated",
            details: { changes: @record.previous_changes, duplicate_review: params.dig(:patient, :duplicate_reason) })
          destination = @collection_path
          if params[:chart_context] == "1"
            patient = @record.is_a?(Patient) ? @record : @record.try(:patient)
            section = { "Patient" => "information", "Appointment" => "visits", "Consultation" => "notes", "TreatmentPlan" => "notes", "MedicationRecord" => "mar" }[@record.class.name]
            destination = patient_chart_path(patient, section: section) if patient && section
          end
          redirect_to destination, notice: "Saved.", status: :see_other
        else
          render "patient_portal/records/form", status: :unprocessable_content
        end
      end
    rescue ActiveRecord::StaleObjectError, ActiveRecord::RecordNotUnique
      @record.errors.add(:base, "This record changed or was already submitted. Reload before trying again.")
      render "patient_portal/records/form", status: :conflict
    end

    def after_patient_save
    end
  end
end
