module PropertyUnitAssignment
  extend ActiveSupport::Concern
  included do
    belongs_to :property_unit, optional: true
    before_validation :assign_property_unit, on: :create
    validate :validate_property_unit
  end

  def effective_property_unit
    property_unit || property&.default_rental_unit
  end

  private

  def assign_property_unit
    self.property_unit ||= if respond_to?(:tenant) && tenant
      tenant.effective_property_unit
    elsif respond_to?(:previous) && previous
      previous.effective_property_unit
    elsif property && property.property_units.count == 1
      property.default_rental_unit
    end
  end

  def validate_property_unit
    unit = effective_property_unit
    errors.add(:property_unit, "must belong to this property and organization") unless unit && unit.property_id == property_id && unit.account_id == account_id
    if new_record? && property_unit.nil? && property&.property_units&.count.to_i > 1
      errors.add(:property_unit, "must be selected")
    end
    if persisted? && will_save_change_to_property_unit_id?
      errors.add(:property_unit, "cannot change; create a new occupancy or linked historical record")
    end
    if respond_to?(:tenant) && tenant && tenant.effective_property_unit != unit
      errors.add(:tenant, "must belong to the selected unit")
    end
    if respond_to?(:property_lease) && property_lease && property_lease.effective_property_unit != unit
      errors.add(:property_lease, "must belong to the selected unit")
    end
    if respond_to?(:previous) && previous && previous.effective_property_unit != unit
      errors.add(:previous, "must belong to the selected unit")
    end
    if is_a?(PropertyLease) && tenants.any? { |tenant| tenant.effective_property_unit != unit }
      errors.add(:tenants, "must belong to the selected unit")
    end
  end
end
