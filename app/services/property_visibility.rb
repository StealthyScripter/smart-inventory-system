class PropertyVisibility
  def self.allowed?(record, tenant, user)
    return false unless record.account_id == tenant.account_id
    return false if record.respond_to?(:effective_property_unit) && record.effective_property_unit != tenant.effective_property_unit
    case record
    when PropertyLease
      record.released_to_tenants? && record.status != "draft" && record.tenants.exists?(id: tenant.id)
    when MaintenanceRequest
      record.tenant_id == tenant.id && record.property_id == tenant.property_id
    else
      return false unless record.is_a?(PropertyCondition)
      owns = record.tenant_id == tenant.id && record.reporter_id == user.id
      released = record.released_to_tenants? && (record.tenant_id.nil? || record.tenant_id == tenant.id) &&
        ((record.property_lease && record.property_lease.tenants.exists?(id: tenant.id)) || record.tenant_id == tenant.id)
      record.property_id == tenant.property_id && (owns || released)
    end
  end
end
