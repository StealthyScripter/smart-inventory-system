class PropertyCondition < ApplicationRecord
  include AccountOwnedLink
  include PropertyUnitAssignment
  TYPES = %w[move_in periodic move_out damage maintenance].freeze
  CATEGORIES = %w[good fair poor damaged requires_maintenance].freeze
  belongs_to :account
  belongs_to :property
  belongs_to :tenant, optional: true
  belongs_to :property_lease, optional: true
  belongs_to :previous, class_name: "PropertyCondition", optional: true
  belongs_to :reporter, class_name: "User"
  has_many :property_documents, as: :record, dependent: :restrict_with_error
  account_owned_link :property
  account_owned_link :tenant
  account_owned_link :property_lease
  account_owned_link :previous
  validates :inspection_date, :area, :description, presence: true
  validates :record_type, inclusion: { in: TYPES }
  validates :condition, inclusion: { in: CATEGORIES }
  validates :repair_status, inclusion: { in: %w[not_applicable unresolved scheduled in_progress repaired] }
  validates :repair_cost, numericality: { greater_than_or_equal_to: 0, less_than: 10_000_000_000 }, allow_nil: true
  validates :description, :damage_description, :notes, :internal_notes, length: { maximum: 10000 }
  validate do
    errors.add(:inspection_date, "cannot be future") if inspection_date && inspection_date > Date.current
    errors.add(:tenant, "must belong to this property") if tenant && tenant.property_id != property_id
    errors.add(:property_lease, "must belong to this property") if property_lease && property_lease.property_id != property_id
    errors.add(:tenant, "must be associated with this lease") if tenant && property_lease && !property_lease.tenants.exists?(id: tenant_id)
    if previous && (previous.property_id != property_id || previous.tenant_id != tenant_id)
      errors.add(:previous, "must be this property's same tenancy history")
    end
    errors.add(:follow_up_reason, "is required") if previous && follow_up_reason.blank?
    errors.add(:released_to_tenants, "requires a tenant or lease association") if released_to_tenants? && tenant.nil? && property_lease.nil?
    authorized = tenant_reported? ? TenantAccess.active.exists?(account_id: account_id, tenant_id: tenant_id, user_id: reporter_id) : PropertyMembership.active.exists?(account_id: account_id, user_id: reporter_id)
    errors.add(:reporter, "must be authorized for this property") unless account&.active? && authorized
  end
  # File callbacks need no timestamp mutation on an immutable recorded inspection.
  def touch(*)
    true
  end
  def touch_later(*)
    true
  end
  def readonly?
    persisted?
  end
end
