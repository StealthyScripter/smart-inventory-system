class Tenant < ApplicationRecord
  include AccountOwnedLink
  include PropertyUnitAssignment
  belongs_to :account
  belongs_to :property
  has_many :rent_entries, dependent: :restrict_with_error
  account_owned_link :property
  has_many :property_conditions, dependent: :restrict_with_error
  has_many :property_lease_tenants, dependent: :restrict_with_error
  has_many :property_leases, through: :property_lease_tenants
  has_many :maintenance_requests, dependent: :restrict_with_error
  has_many :tenant_accesses, dependent: :restrict_with_error
  attr_readonly :account_id
  before_validation do
    self.name = [first_name, last_name].reject(&:blank?).join(" ") if first_name.present? || last_name.present?
    self.status = "inactive" if will_save_change_to_active? && !active?
  end
  validates :name, presence: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :status, inclusion: { in: %w[active pending moved_out inactive] }
  validates :notes, length: { maximum: 10000 }
  validate do
    %w[move_in_date move_out_date].each do |field|
      errors.add(field, "must be a valid date") if public_send("#{field}_before_type_cast").present? && public_send(field).nil?
    end
    errors.add(:move_out_date, "must follow move-in") if move_in_date && move_out_date && move_out_date < move_in_date
  end
  validate :preserve_property_history

  private

  def preserve_property_history
    errors.add(:property, "cannot change after rent is recorded; create a new tenancy") if persisted? && will_save_change_to_property_id? && (rent_entries.exists? || property_lease_tenants.exists? || maintenance_requests.exists? || property_conditions.exists?)
  end
end
