module PropertyPortal
  class ConditionsController < BaseController
    def index
      @conditions = scope.order(inspection_date: :desc, id: :desc)
      @conditions = @conditions.where(record_type: params[:record_type]) if params[:record_type].present?
      @conditions = @conditions.where("LOWER(area) LIKE ?", "%#{PropertyCondition.sanitize_sql_like(params[:q].to_s.downcase)}%") if params[:q].present?
      @conditions = @conditions.to_a.select { |record| property_manager? || PropertyVisibility.allowed?(record, property_tenant, current_user) }
    end
    def show
      @condition = scope.find(params[:id])
      head :not_found unless property_manager? || PropertyVisibility.allowed?(@condition, property_tenant, current_user)
    end
    def new
      @condition = PropertyCondition.new(inspection_date: Date.current, record_type: property_manager? ? "move_in" : "damage")
      @condition.property = Property.where(account: property_account).find(params[:property_id]) if property_manager? && params[:property_id].present?
      if params[:previous_id].present? && property_manager?
        @condition.previous = scope.find(params[:previous_id])
        @condition.assign_attributes(@condition.previous.attributes.slice("property_id", "tenant_id", "property_lease_id", "area", "item"))
      end
    end
    def create
      @condition = PropertyCondition.new(account: property_account, reporter: current_user)
      PropertyCondition.transaction do
        fields = %i[inspection_date area item condition description damage_description notes record_type]
        fields += %i[property_id property_unit_id tenant_id property_lease_id previous_id record_type repair_status repair_cost internal_notes released_to_tenants follow_up_reason] if property_manager?
        data = params.require(:property_condition).permit(*fields)
        if property_manager?
          data[:property_id] = Property.where(account: property_account).find(data[:property_id]).id
          data[:tenant_id] = Tenant.where(account: property_account).find(data[:tenant_id]).id if data[:tenant_id].present?
          data[:property_lease_id] = PropertyLease.where(account: property_account).find(data[:property_lease_id]).id if data[:property_lease_id].present?
          data[:previous_id] = scope.find(data[:previous_id]).id if data[:previous_id].present?
        else
          data = data.merge(property: property_tenant.property, tenant: property_tenant, tenant_reported: true, record_type: (%w[damage periodic].include?(data[:record_type]) ? data[:record_type] : "damage"), released_to_tenants: false)
        end
        @condition.assign_attributes(data)
        @condition.save!
        PropertyUploads.attach!(@condition, params[:files], actor: current_user)
        AuditLog.record!(actor: current_user, auditable: @condition, action: "property_condition_recorded")
      end
      redirect_to destination(@condition), notice: "Historical condition record saved.", status: :see_other
    rescue ActiveRecord::RecordInvalid, ArgumentError => error
      @condition.errors.add(:base, error.message) if @condition.errors.empty?
      render :new, status: :unprocessable_content
    end
    private
    def scope
      records = PropertyCondition.where(account: property_account)
      property_manager? ? records : property_tenant.effective_property_unit.records(PropertyCondition)
    end
    def destination(record)
      property_manager? ? property_condition_path(record, **manager_record_context_options(record)) : "/property/tenant/conditions/#{record.id}"
    end
    helper_method :destination
  end
end
