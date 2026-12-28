class MaintenanceRequest < ApplicationRecord
  include AccountOwnedLink
  include PropertyUnitAssignment
  STATUSES = %w[submitted acknowledged in_progress resolved closed].freeze
  belongs_to :account
  belongs_to :property
  belongs_to :tenant, optional: true
  belongs_to :reporter, class_name: "User"
  belongs_to :responsible_user, class_name: "User", optional: true
  has_many :maintenance_messages, dependent: :restrict_with_error
  has_many :property_documents, as: :record, dependent: :restrict_with_error
  account_owned_link :property
  account_owned_link :tenant
  attr_readonly :account_id, :property_id, :tenant_id, :reporter_id
  validates :title, :description, :reported_on, :contact_channel, presence: true
  validates :title, length: { maximum: 300 }
  validates :description, :internal_notes, :resolution_notes, length: { maximum: 10000 }
  validates :category, inclusion: { in: %w[general plumbing electrical heating appliance structural other] }
  validates :status, inclusion: { in: STATUSES }
  validates :contact_channel, inclusion: { in: %w[phone email messaging in_person tenant_workspace other] }
  before_validation { self.resolved_on ||= Date.current if status.in?(%w[resolved closed]) }
  validate do
    if new_record?
      authorized = PropertyMembership.active.exists?(account_id: account_id, user_id: reporter_id) || TenantAccess.active.exists?(account_id: account_id, tenant_id: tenant_id, user_id: reporter_id)
      errors.add(:reporter, "must be authorized for this property") unless authorized && account&.active?
    end
    errors.add(:tenant, "must occupy this property") if tenant && tenant.property_id != property_id
    errors.add(:reported_on, "cannot be future") if reported_on && reported_on > Date.current
    errors.add(:resolved_on, "must follow report and not be future") if resolved_on && ((reported_on && resolved_on < reported_on) || resolved_on > Date.current)
    errors.add(:resolution_notes, "are required when resolving") if status.in?(%w[resolved closed]) && resolution_notes.blank?
    if responsible_user && !PropertyMembership.active.exists?(account_id: account_id, user_id: responsible_user_id)
      errors.add(:responsible_user, "must be an authorized Property Manager")
    end
  end
  before_destroy { throw(:abort) }
end
