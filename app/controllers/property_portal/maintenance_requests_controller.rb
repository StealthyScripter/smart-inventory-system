module PropertyPortal
  class MaintenanceRequestsController < BaseController
    def index
      @requests = scope.includes(:property, :tenant).order(reported_on: :desc, id: :desc)
      @requests = @requests.where(status: params[:status]) if params[:status].present?
      @requests = @requests.where("LOWER(title) LIKE ?", "%#{MaintenanceRequest.sanitize_sql_like(params[:q].to_s.downcase)}%") if params[:q].present?
    end
    def show
      @request = scope.find(params[:id])
    end
    def new
      @request = MaintenanceRequest.new(reported_on: Date.current, contact_channel: property_manager? ? "phone" : "tenant_workspace")
      @request.property = Property.where(account: property_account).find(params[:property_id]) if property_manager? && params[:property_id].present?
    end
    def edit
      return head :forbidden unless property_manager?
      @request = scope.find(params[:id])
      render :new
    end
    def create
      @request = MaintenanceRequest.new(account: property_account, reporter: current_user)
      persist
    end
    def update
      return head :forbidden unless property_manager?
      @request = scope.find(params[:id])
      persist
    end
    private
    def scope
      records = MaintenanceRequest.where(account: property_account)
      property_manager? ? records : records.where(tenant: property_tenant, property: property_tenant.property)
    end
    def persist
      MaintenanceRequest.transaction do
        fields = property_manager? ? %i[title description category reported_on contact_channel status responsible_user_id resolved_on resolution_notes internal_notes property_id property_unit_id tenant_id lock_version] : %i[title description category]
        data = params.require(:maintenance_request).permit(*fields)
        if @request.persisted?
          data = data.except(:property_id, :tenant_id)
        data.delete(:property_unit_id) if @request.persisted?
        elsif property_manager?
          data[:property_id] = Property.where(account: property_account).find(data[:property_id]).id
          data[:tenant_id] = Tenant.where(account: property_account).find(data[:tenant_id]).id if data[:tenant_id].present?
        else
          data = data.merge(property: property_tenant.property, tenant: property_tenant, reported_on: Date.current, contact_channel: "tenant_workspace", status: "submitted")
        end
        @request.assign_attributes(data)
        @request.save!
        PropertyUploads.attach!(@request, params[:files], actor: current_user)
        AuditLog.record!(actor: current_user, auditable: @request, action: "property_maintenance_saved", details: { changes: @request.previous_changes })
      end
      redirect_to destination(@request), notice: "Maintenance request saved.", status: :see_other
    rescue ActiveRecord::RecordInvalid, ArgumentError => error
      @request.errors.add(:base, error.message) if @request.errors.empty?
      render :new, status: :unprocessable_content
    rescue ActiveRecord::StaleObjectError
      @request.errors.add(:base, "Request changed; reload before editing.")
      render :new, status: :conflict
    end
    def destination(record)
      property_manager? ? property_maintenance_request_path(record, **manager_record_context_options(record)) : "/property/tenant/maintenance_requests/#{record.id}"
    end
    helper_method :destination
  end
end
