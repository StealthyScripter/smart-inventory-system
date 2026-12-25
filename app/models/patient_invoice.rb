class PatientInvoice < ApplicationRecord
  include AccountOwnedLink
  belongs_to :account
  belongs_to :patient
  belongs_to :appointment, optional: true
  belongs_to :consultation, optional: true
  belongs_to :recorder, class_name: "User"
  has_many :patient_invoice_lines, dependent: :restrict_with_error
  has_many :patient_financial_entries, dependent: :restrict_with_error
  account_owned_link :patient
  account_owned_link :appointment
  account_owned_link :consultation
  attr_readonly :account_id, :patient_id, :identifier
  attr_accessor :financial_actor, :financial_reason, :issuing
  before_validation(on: :create) { self.identifier ||= "INV-#{SecureRandom.uuid}" }
  validates :invoice_date, :due_date, :identifier, presence: true
  validates :currency, inclusion: { in: ClinicService::CURRENCIES }
  validates :status, inclusion: { in: %w[draft issued void] }
  validates :discount, numericality: { greater_than_or_equal_to: 0 }
  validates :tax_rate, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 100 }
  before_destroy { throw(:abort) }
  validate do
    errors.add(:due_date, "must not precede the invoice date") if invoice_date && due_date && due_date < invoice_date
    [appointment, consultation].compact.each { |r| errors.add(:base, "Visit must belong to this patient") if r.patient_id != patient_id }
    if persisted? && status_in_database != "draft"
      allowed = %w[status voided_at lock_version updated_at]
      errors.add(:base, "Issued invoice details are immutable") if (changed - allowed).any?
      errors.add(:status, "can only be voided with no financial entries") unless status == "void" && patient_financial_entries.empty?
    end
    errors.add(:base, "Use the issuance workflow") if status == "issued" && status_in_database != "issued" && !issuing
    errors.add(:financial_reason, "is required") if persisted? && financial_reason.to_s.strip.length < 5
    grant = ClinicMembership.active.find_by(account_id: account_id, user_id: financial_actor&.id)
    errors.add(:financial_actor, "must be authorized billing staff") unless grant && %w[billing administrator].any? { |role| grant.allows?(role, :billing) }
  end
  after_save do
    AuditLog.record!(actor: financial_actor, auditable: self, action: "clinic_invoice_saved", details: { changes: previous_changes, reason: financial_reason })
  end

  def balance
    return BigDecimal("0") if status == "void"
    total + PatientFinancialEntry.where(patient_invoice_id: id).sum(&:balance_effect)
  end
  def cash_received
    PatientFinancialEntry.where(patient_invoice_id: id).sum(&:cash_effect)
  end
  def display_status(on: Date.current)
    return status if status.in?(%w[draft void])
    return "paid" if balance.zero?
    return "overdue" if due_date < on
    balance < total ? "partially_paid" : "issued"
  end
end
