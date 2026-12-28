class PropertyLease < ApplicationRecord
  include AccountOwnedLink
  include PropertyUnitAssignment
  STATUSES = %w[draft active renewed expired terminated archived].freeze
  belongs_to :account
  belongs_to :property
  belongs_to :previous, class_name: "PropertyLease", optional: true
  has_many :property_lease_tenants, dependent: :restrict_with_error
  has_many :tenants, through: :property_lease_tenants
  has_many :property_documents, as: :record, dependent: :restrict_with_error
  account_owned_link :property
  account_owned_link :previous
  attr_readonly :account_id, :property_id, :identifier
  before_validation(on: :create) { self.identifier ||= "LEASE-#{SecureRandom.uuid}"; self.currency ||= account&.currency }
  validates :identifier, :start_date, :end_date, presence: true
  validates :identifier, uniqueness: true
  validates :status, inclusion: { in: STATUSES }
  validates :monthly_rent, :security_deposit, numericality: { greater_than_or_equal_to: 0, less_than: 10_000_000_000 }
  validates :rent_due_day, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 31 }
  validates :notes, length: { maximum: 10000 }
  validate do
    errors.add(:currency, "must match the workspace") unless currency == account&.currency
    errors.add(:end_date, "must follow start") if start_date && end_date && end_date < start_date
    errors.add(:previous, "must be this property's earlier lease") if previous && (previous.property_id != property_id || (persisted? && previous.id >= id))
    errors.add(:tenants, "must include at least one authorized tenant") if tenants.empty?
    errors.add(:tenants, "must belong to this property and workspace") if tenants.any? { |tenant| tenant.property_id != property_id || tenant.account_id != account_id }
    %w[start_date end_date].each { |field| errors.add(field, "must be valid") if public_send("#{field}_before_type_cast").present? && public_send(field).nil? }
    errors.add(:status, "cannot return a finalized lease to draft") if persisted? && status_in_database != "draft" && status == "draft"
    if persisted? && status_in_database != "draft" && (will_save_change_to_start_date? || will_save_change_to_end_date?)
      errors.add(:base, "Keep existing lease dates; record a linked renewal instead")
    end
  end
  before_destroy { throw(:abort) }
end
