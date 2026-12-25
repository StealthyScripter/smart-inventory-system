class PatientFinancialEntry < ApplicationRecord
  belongs_to :account
  belongs_to :patient
  belongs_to :patient_invoice
  belongs_to :recorder, class_name: "User"
  belongs_to :reversal_of, class_name: "PatientFinancialEntry", optional: true
  attr_accessor :posting_authorized
  validates :entry_type, inclusion: { in: %w[payment refund credit debit reversal] }
  validates :amount, numericality: { greater_than: 0, less_than: 1_000_000_000 }
  validates :entry_date, :submission_token, :reason, presence: true
  validate do
    errors.add(:base, "Use the locked billing posting workflow") unless posting_authorized
    errors.add(:entry_date, "cannot be in the future") if entry_date && entry_date > Date.current
    invoice = patient_invoice
    errors.add(:base, "Invoice ownership/currency must match") unless invoice && invoice.account_id == account_id && invoice.patient_id == patient_id && invoice.currency == currency
    errors.add(:base, "Invoice must be issued") unless invoice&.status == "issued"
    grant = ClinicMembership.active.find_by(account_id: account_id, user_id: recorder_id)
    errors.add(:recorder, "must be authorized billing staff") unless grant && %w[billing administrator].any? { |role| grant.allows?(role, :billing) }
  end
  def readonly?
    persisted?
  end
  def balance_effect
    return -reversal_of.balance_effect if entry_type == "reversal"
    %w[payment credit].include?(entry_type) ? -amount : amount
  end
  def cash_effect
    return -reversal_of.cash_effect if entry_type == "reversal"
    return amount if entry_type == "payment"
    entry_type == "refund" ? -amount : BigDecimal("0")
  end
end
