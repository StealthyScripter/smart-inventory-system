class PatientInvoiceLine < ApplicationRecord
  belongs_to :patient_invoice
  belongs_to :clinic_service, optional: true
  validates :description, presence: true
  validates :quantity, numericality: { greater_than: 0, less_than: 1_000_000 }
  validates :unit_price, numericality: { greater_than_or_equal_to: 0, less_than: 1_000_000_000 }
  before_validation { self.amount = (quantity * unit_price).round(2, BigDecimal::ROUND_HALF_UP) if quantity && unit_price }
  validate do
    errors.add(:base, "Issued invoice lines cannot change") unless patient_invoice&.status == "draft"
    if clinic_service && (clinic_service.account_id != patient_invoice.account_id || clinic_service.currency != patient_invoice.currency)
      errors.add(:clinic_service, "must match the invoice organization and currency")
    end
  end
  def readonly?
    persisted? && patient_invoice.status != "draft"
  end
end
