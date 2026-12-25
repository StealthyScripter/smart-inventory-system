class PropertyLeaseTenant < ApplicationRecord
  include AccountOwnedLink
  belongs_to :account
  belongs_to :property_lease
  belongs_to :tenant
  account_owned_link :property_lease
  account_owned_link :tenant
  validates :tenant_id, uniqueness: { scope: :property_lease_id }
  before_validation { self.account ||= property_lease&.account }
  validate do
    errors.add(:tenant, "must belong to the leased property") if tenant && property_lease && tenant.property_id != property_lease.property_id
  end
end
