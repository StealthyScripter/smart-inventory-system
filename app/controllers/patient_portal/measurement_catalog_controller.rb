module PatientPortal
  class MeasurementCatalogController < BaseController
    before_action do
      head :forbidden unless clinic_can?(:observations) || clinic_can?(:vital_signs)
    end
    before_action -> { require_clinic_permission(:observations) }, only: [:edit, :update]
    def index
      @types = clinic_can?(:observations) ? PatientMeasurements.types - ["flowsheet_note"] : PatientMeasurements::VITAL_TYPES
      @catalog_settings = ClinicalMeasurementSetting.where(account: clinic_account).index_by(&:measurement_type)
      @catalog_configuration = true
      @types = @types.select { |type| [type.humanize, @catalog_settings[type]&.display_name].compact.any? { |label| label.downcase.include?(params[:q].to_s.strip.downcase) } } if params[:q].present?
    end

    def edit
      load_setting
    end

    def update
      load_setting
      attributes = params.require(:clinical_measurement_setting).permit(:display_name, :category, :preferred_unit, :lower_limit, :upper_limit, :reference_source, :reference_context, :reference_confirmed, :available, :lock_version)
      ClinicalMeasurementSetting.transaction do
        @setting.lock! if @setting.persisted?
        @setting.assign_attributes(attributes)
        if @setting.save
          AuditLog.record!(actor: current_user, auditable: @setting, action: "clinical_measurement_configured", details: { changes: @setting.previous_changes })
          return redirect_to patient_measurement_catalog_path, status: :see_other
        end
      end
      render :edit, status: :unprocessable_content
    rescue ActiveRecord::StaleObjectError, ActiveRecord::RecordNotUnique
      @setting.errors.add(:base, "Settings changed; reload before saving")
      render :edit, status: :conflict
    end

    private

    def load_setting
      type = params[:measurement_type]
      raise ActiveRecord::RecordNotFound unless (PatientMeasurements.types - ["flowsheet_note"]).include?(type)
      @setting = ClinicalMeasurementSetting.find_or_initialize_by(account: clinic_account, measurement_type: type)
      if @setting.new_record?
        @setting.assign_attributes(display_name: type.humanize, preferred_unit: PatientMeasurements.unit(type), category: helpers.base_flowsheet_groups([type]).keys.first)
      end
    end
  end
end
