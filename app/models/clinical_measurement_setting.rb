class ClinicalMeasurementSetting < ApplicationRecord
  CATEGORIES = ["Vital Signs", "Assessment", "Body measurements", "Lifestyle and wellbeing", "Blood count", "Glucose and metabolic results", "Lipids", "Kidney function and electrolytes", "Liver function", "Other laboratory results", "Other recorded observations"].freeze
  belongs_to :account
  attr_readonly :account_id, :measurement_type
  attr_accessor :reference_confirmed
  validates :measurement_type, inclusion: { in: PatientMeasurements.types - ["flowsheet_note"] }, uniqueness: { scope: :account_id }
  validates :display_name, presence: true, length: { maximum: 100 }
  validates :category, inclusion: { in: CATEGORIES }
  validates :available, inclusion: { in: [true, false] }
  validates :reference_source, length: { maximum: 60 }
  validates :reference_context, length: { maximum: 500 }
  validate do
    errors.add(:preferred_unit, "must be a supported unit") unless PatientMeasurements.units(measurement_type).include?(preferred_unit)
    if reference_present?
      values = %w[lower_limit upper_limit].map do |attribute|
        BigDecimal(public_send("#{attribute}_before_type_cast").to_s, exception: false)
      end
      unless PatientMeasurements::NUMERIC.key?(measurement_type) && values.all? { |n| n&.finite? } && values.first <= values.last && reference_source.present? && reference_context.present?
        errors.add(:base, "Enter ordered finite numeric reference limits, documented source and applicable clinical context")
      end
      if %w[lower_limit upper_limit reference_source reference_context preferred_unit].any? { |key| will_save_change_to_attribute?(key) } && reference_confirmed != "1"
        errors.add(:base, "Confirm the documented reference defaults; applicability must also be confirmed for each patient/sample")
      end
    end
  end

  def reference_present?
    lower_limit.present? || upper_limit.present? || reference_source.present? || reference_context.present?
  end

  def reference_snapshot
    snapshot = PatientReferenceRange.build(low: lower_limit, high: upper_limit, unit: preferred_unit, source: reference_source, confirmed: "1")
    JSON.generate(JSON.parse(snapshot).merge("context" => reference_context, "catalog_version" => lock_version))
  end
end
