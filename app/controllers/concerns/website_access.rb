# Additional realm checks only when an explicit public hostname is configured.
# Existing permission definitions and unconfigured installations are unchanged.
module WebsiteAccess
  private

  def website_invitation_allowed?(invitation)
    site = request.env["smart_suite.website"]
    return true unless site&.[]("account_id")
    return false unless invitation.account_id == site["account_id"]
    return true unless site["property_id"] && invitation.is_a?(TenantAccess)

    invitation.tenant.property_id == site["property_id"]
  end

  def website_password_allowed?(user, product:)
    site = request.env["smart_suite.website"]
    return true unless site&.[]("account_id")
    if product == "property"
      managers = user.property_memberships.active.where(account_id: site["account_id"]).joins(:account).merge(Account.active)
      tenants = user.tenant_accesses.active.where(account_id: site["account_id"]).joins(:account).merge(Account.active)
      tenants = tenants.joins(:tenant).where(tenants: { property_id: site["property_id"] }) if site["property_id"]
      managers.exists? || tenants.exists?
    else
      user.clinic_memberships.active.where(account_id: site["account_id"]).joins(:account).merge(Account.active).exists? ||
        user.patient_accesses.active.where(account_id: site["account_id"]).joins(:account).merge(Account.active).exists?
    end
  end
end
