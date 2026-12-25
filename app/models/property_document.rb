class PropertyDocument < ApplicationRecord
  belongs_to :account
  belongs_to :record, polymorphic: true
  belongs_to :uploader, class_name: "User"
  has_one_attached :file
  validates :record_type, inclusion: { in: %w[PropertyLease MaintenanceRequest PropertyCondition] }
  validate do
    manager = PropertyMembership.active.exists?(account_id: account_id, user_id: uploader_id)
    tenant_grants = TenantAccess.active.where(account_id: account_id, user_id: uploader_id).includes(:tenant)
    errors.add(:uploader, "must be authorized for this record") unless account&.active? && (manager || tenant_grants.any? { |grant| PropertyVisibility.allowed?(record, grant.tenant, uploader) })
    errors.add(:record, "must belong to this workspace") if record && record.account_id != account_id
    errors.add(:file, "is required") unless file.attached?
    if file.attached?
      errors.add(:file, "must be a supported image, PDF or plain text") unless %w[image/png image/jpeg image/webp application/pdf text/plain].include?(file.blob.content_type)
      errors.add(:file, "must be at most 10MB") if file.blob.byte_size > 10.megabytes
    end
  end
  # Active Storage normally touches the parent after attaching. This immutable
  # document already has a recording timestamp; attachment callbacks need no update.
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
