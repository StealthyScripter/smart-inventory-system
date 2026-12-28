module PropertyPortal
  class RecordsController < Workspace::RecordsController
    include PropertyAccess
    layout "property"
    before_action :require_property_manager
    before_action :validate_manager_context
    def index
      @records = records.order(id: :desc)
      @records = @records.where("LOWER(name) LIKE ?", "%#{@record_class.sanitize_sql_like(params[:q].to_s.downcase)}%") if params[:q].present? && @record_class.column_names.include?("name")
      @records = @records.where(status: params[:status]) if params[:status].present? && @record_class.column_names.include?("status")
      @records = @records.offset(([params[:page].to_i, 1].max - 1) * 25).limit(25)
      render "property_portal/records/index"
    end
    def new
      @record = records.new
      @record.property_id = Property.where(account: property_account).find(params[:property_id]).id if @record.respond_to?(:property_id) && params[:property_id].present?
      render "property_portal/records/form"
    end
    def edit
      @record = records.find(params[:id])
      render "property_portal/records/form"
    end
    def show
      @record = records.find(params[:id])
      render "property_portal/records/show"
    end
    private
    def record_params
      super.tap do |data|
        if @record_class.column_names.include?("property_unit_id")
          id = params.require(@record_class.model_name.param_key)[:property_unit_id]
          data[:property_unit_id] = PropertyUnit.where(account: property_account).find(id).id if id.present?
          if @record&.persisted? && data[:property_unit_id]
            raise ActionController::BadRequest unless @record.effective_property_unit.id == data[:property_unit_id]
            data.delete(:property_unit_id)
          end
        end
      end
    end

    def workspace_account
      property_account
    end
    def require_business_access
      property_product_allowed
      require_property_access unless performed?
    end
    def save_record
      @record.class.transaction do
        if @record.save
          AuditLog.record!(actor: current_user, auditable: @record, action: "property_record_saved", details: { changes: @record.previous_changes, reason: (@record.receipt_reason if @record.respond_to?(:receipt_reason)) })
          section = { "Property" => "profile", "Tenant" => "tenants", "RentEntry" => "payments" }[@record.class.name]
          if @record.is_a?(Property) && params[:manager_workspace] == "1"
            destination = property_project_path(@record, section: "profile")
          else
            destination = manager_workspace_destination(@record, section: section, fallback: @collection_path)
          end
          redirect_to destination, notice: "Saved.", status: :see_other
        else
          render "property_portal/records/form", status: :unprocessable_content
        end
      end
    rescue ActiveRecord::StaleObjectError, ActiveRecord::RecordNotUnique
      @record.errors.add(:base, "This record changed. Reload before editing.")
      render "property_portal/records/form", status: :conflict
    end
  end
end
