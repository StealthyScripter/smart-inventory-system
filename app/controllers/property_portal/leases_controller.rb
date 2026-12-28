module PropertyPortal
  class LeasesController < BaseController
    before_action :require_property_manager
    def index
      @leases = PropertyLease.where(account: property_account).includes(:property, :tenants).order(start_date: :desc)
      @leases = @leases.where(status: params[:status]) if params[:status].present?
      @leases = @leases.where("identifier LIKE ?", "%#{PropertyLease.sanitize_sql_like(params[:q])}%") if params[:q].present?
    end
    def show
      @lease = PropertyLease.where(account: property_account).find(params[:id])
    end
    def new
      @lease = PropertyLease.new(currency: property_account.currency)
      @lease.property = Property.where(account: property_account).find(params[:property_id]) if params[:property_id].present?
      if params[:previous_id].present?
        previous = PropertyLease.where(account: property_account).find(params[:previous_id])
        @lease.assign_attributes(previous.attributes.slice("property_id", "monthly_rent", "security_deposit", "currency", "rent_due_day"))
        @lease.previous = previous
      end
    end
    def edit
      @lease = PropertyLease.where(account: property_account).find(params[:id])
      render :new
    end
    def create
      @lease = PropertyLease.new(account: property_account)
      persist
    end
    def update
      @lease = PropertyLease.where(account: property_account).find(params[:id])
      persist
    end
    private
    def persist
      PropertyLease.transaction do
        data = params.require(:property_lease).permit(:property_id, :property_unit_id, :previous_id, :start_date, :end_date, :monthly_rent, :security_deposit, :rent_due_day, :status, :released_to_tenants, :notes, :lock_version, tenant_ids: [])
        data.delete(:tenant_ids)
        data.delete(:property_id) if @lease.persisted?
        data.delete(:property_unit_id) if @lease.persisted?
        @lease.assign_attributes(data)
        @lease.property = Property.where(account: property_account).find(data[:property_id]) if data[:property_id].present?
        @lease.previous = PropertyLease.where(account: property_account).find(data[:previous_id]) if data[:previous_id].present?
        @lease.currency ||= property_account.currency
        ids = Array(params.dig(:property_lease, :tenant_ids)).reject(&:blank?).map(&:to_i).uniq
        tenants = Tenant.where(account: property_account, id: ids).to_a
        raise ActiveRecord::RecordNotFound unless tenants.size == ids.size
        if @lease.persisted? && @lease.status_in_database != "draft" && @lease.tenant_ids.sort != ids.sort
          @lease.errors.add(:tenants, "cannot change after a lease is finalized; record a renewal")
          raise ActiveRecord::RecordInvalid, @lease
        end
        @lease.tenants = tenants
        @lease.save!
        PropertyUploads.attach!(@lease, params[:files], actor: current_user)
        AuditLog.record!(actor: current_user, auditable: @lease, action: "property_lease_saved", details: { changes: @lease.previous_changes, tenants: ids })
      end
      redirect_to property_lease_path(@lease, **manager_record_context_options(@lease)), notice: "Lease saved; existing documents retained.", status: :see_other
    rescue ActiveRecord::RecordInvalid, ArgumentError => error
      @lease.errors.add(:base, error.message) if @lease.errors.empty?
      render :new, status: :unprocessable_content
    rescue ActiveRecord::StaleObjectError
      @lease.errors.add(:base, "Lease changed; reload before saving.")
      render :new, status: :conflict
    end
  end
end
