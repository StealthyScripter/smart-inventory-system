class PropertyPaymentEvent < ApplicationRecord
  include AccountOwnedLink
  delegate :effective_property_unit, to: :rent_entry
  belongs_to :account
  belongs_to :tenant
  belongs_to :property
  belongs_to :rent_entry
  belongs_to :recorder, class_name: "User", optional: true
  account_owned_link :tenant
  account_owned_link :property
  account_owned_link :rent_entry
  validates :event_type, inclusion: { in: %w[receipt adjustment legacy_opening legacy_adjustment] }
  validates :amount, numericality: { other_than: 0 }
  validates :reason, presence: true
  validate do
    if rent_entry && (rent_entry.tenant_id != tenant_id || rent_entry.property_id != property_id || rent_entry.currency != currency)
      errors.add(:base, "Payment relationships and currency must match")
    end
    unless event_type.start_with?("legacy_")
      errors.add(:recorder, "must be a Property Manager") unless PropertyMembership.active.exists?(account_id: account_id, user_id: recorder_id) && account&.active?
      errors.add(:received_on, "is required and cannot be future") if received_on.nil? || received_on > Date.current
    end
  end
  def readonly?
    persisted?
  end
end
