class RentEntry < ApplicationRecord
  include AccountOwnedLink
  include PropertyUnitAssignment
  belongs_to :account
  belongs_to :tenant
  belongs_to :property
  belongs_to :property_lease, optional: true
  has_many :property_payment_events, dependent: :restrict_with_error
  account_owned_link :tenant
  account_owned_link :property
  account_owned_link :property_lease
  attr_accessor :property_recorder, :received_on, :payment_method, :reference, :submission_token, :receipt_reason, :posting_type
  attr_readonly :account_id, :property_id, :currency
  before_validation do
    self.period = period.beginning_of_month if period
    self.property ||= tenant&.property
    self.currency ||= account&.currency
    self.received_on = Date.iso8601(received_on) if received_on.is_a?(String) && received_on.present?
  rescue Date::Error
    self.received_on = nil
  end
  validates :period, presence: true, uniqueness: { scope: [:tenant_id, :charge_type] }
  validates :amount_due, numericality: { greater_than_or_equal_to: 0, less_than: 10_000_000_000 }
  validates :amount_paid, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: :amount_due }
  validates :charge_type, inclusion: { in: %w[rent security_deposit] }
  validates :receipt_reason, length: { maximum: 2000 }
  validate do
    if property_recorder && persisted? && (will_save_change_to_amount_due? || will_save_change_to_amount_paid?) && receipt_reason.to_s.strip.length < 5
      errors.add(:receipt_reason, "must explain the financial correction")
    end
    if persisted? && (will_save_change_to_tenant_id? || will_save_change_to_period? || will_save_change_to_charge_type?)
      errors.add(:base, "Tenant, period and charge type cannot change after recording")
    end
    errors.add(:currency, "must match the workspace") unless currency == account&.currency
    errors.add(:property, "must match the tenant") if tenant && tenant.property_id != property_id
    if property_lease && (property_lease.property_id != property_id || !property_lease.tenants.exists?(id: tenant_id))
      errors.add(:property_lease, "must be this tenant's lease")
    end
    if property_recorder && will_save_change_to_amount_paid? && amount_paid != amount_paid_in_database.to_d
      errors.add(:received_on, "is required and cannot be future") if received_on.blank? || received_on > Date.current
    end
    errors.add(:due_on, "must be valid") if due_on_before_type_cast.present? && due_on.nil?
  end
  after_save :preserve_payment_change
  before_destroy { throw(:abort) }
  def balance
    amount_due - amount_paid
  end
  def payment_status
    return "paid" if balance.zero?
    return "overdue" if due_on && due_on < Date.current
    amount_paid.positive? ? "partially_paid" : "unpaid"
  end
  private
  def preserve_payment_change
    return unless saved_change_to_amount_paid?
    before, after = saved_change_to_amount_paid
    delta = after.to_d - before.to_d
    return if delta.zero?
    kind = property_recorder ? (posting_type || (previously_new_record? ? "receipt" : "adjustment")) : (previously_new_record? ? "legacy_opening" : "legacy_adjustment")
    property_payment_events.create!(account: account, tenant: tenant, property: property, recorder: property_recorder,
      event_type: kind, amount: delta, currency: currency, received_on: received_on.presence, payment_method: payment_method,
      reference: reference, submission_token: submission_token.presence,
      reason: receipt_reason.presence || (property_recorder ? "Manually recorded receipt" : "Preserved unattributed cumulative change; original receipt date unavailable"))
  end
end
