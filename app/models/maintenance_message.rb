class MaintenanceMessage < ApplicationRecord
  include AccountOwnedLink
  belongs_to :account
  belongs_to :maintenance_request
  belongs_to :author, class_name: "User"
  account_owned_link :maintenance_request
  validates :body, presence: true, length: { maximum: 5000 }
  validate do
    manager = PropertyMembership.active.exists?(account_id: account_id, user_id: author_id)
    resident = TenantAccess.active.exists?(account_id: account_id, tenant_id: maintenance_request&.tenant_id, user_id: author_id)
    errors.add(:author, "must be authorized for this request") unless account&.active? && (manager || (resident && !internal?))
  end
  def readonly?
    persisted?
  end
end
