module PropertyPortal
  class UnitsController < BaseController
    before_action :require_property_manager
    def new
      @property = Property.where(account: property_account).find(params[:property_id])
      @unit = @property.property_units.new(account: property_account)
    end
    def edit
      @unit = PropertyUnit.where(account: property_account).find(params[:id])
      @property = @unit.property
      render :new
    end
    def create
      @property = Property.where(account: property_account).find(params.require(:property_unit)[:property_id])
      @property.with_lock do
        sole = @property.property_units.sole if @property.property_units.count == 1
        empty_default = sole&.standalone? && [Tenant, PropertyLease, RentEntry, MaintenanceRequest, PropertyCondition].none? { |model| sole.records(model).exists? }
        @unit = empty_default ? sole : @property.property_units.new(account: property_account)
        @unit.standalone = false
        persist
      end
    end
    def update
      @unit = PropertyUnit.where(account: property_account).find(params[:id])
      @property = @unit.property
      PropertyUnit.transaction { persist }
    end
    private
    def persist
      @unit.assign_attributes(params.require(:property_unit).permit(:name, :occupancy_status, :rental_amount, :lock_version))
      if @unit.save
        AuditLog.record!(actor: current_user, auditable: @unit, action: "property_unit_saved", details: { changes: @unit.previous_changes })
        redirect_to property_rental_unit_path(@property, unit_id: @unit.id), status: :see_other
      else
        render :new, status: :unprocessable_content
      end
    rescue ActiveRecord::StaleObjectError
      @unit.errors.add(:base, "Unit changed; reload before saving")
      render :new, status: :conflict
    end
  end
end
