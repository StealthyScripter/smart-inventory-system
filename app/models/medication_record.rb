class MedicationRecord < ApplicationRecord
  include ClinicalVersioned
  STATUSES = %w[active on_hold completed discontinued historical].freeze
  belongs_to :consultation, optional: true
  belongs_to :treatment_plan, optional: true
  belongs_to :prescriber, class_name: "User"
  belongs_to :recorder, class_name: "User"
  account_owned_link :consultation
  account_owned_link :treatment_plan
  validates :name, :start_date, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :days_supplied, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 36500 }, allow_nil: true
  validates :quantity_supplied, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :notes, :patient_instructions, length: { maximum: 10000 }
  validate do
    errors.add(:end_date, "must follow start") if end_date && start_date && end_date < start_date
    grant = ClinicMembership.active.find_by(account_id: account_id, user_id: prescriber_id)
    errors.add(:prescriber, "must be a physician in this clinic") unless grant&.roles&.include?("physician")
  end

  def adherence_summary
    reports = patient.patient_observations.current.where(medication_record_id: id, measurement_type: "medication_adherence_report").order(:observed_at, :id)
    reports.map do |record|
      data = JSON.parse(record.normalized_value)
      scheduled = data["scheduled_doses"]
      { observation_id: record.id, from: data["period_start"], to: data["period_end"],
        percentage: (BigDecimal(data["taken_doses"].to_s) / scheduled * 100 if scheduled.positive?), verification: record.verification_status }
    end
  end

  def supply_summary(on: Date.current)
    elapsed = (on - start_date).to_i if start_date && on >= start_date
    remaining = [days_supplied - elapsed, 0].max if days_supplied && elapsed
    { days_since_start: elapsed, days_until_refill: (refill_date ? (refill_date - on).to_i : nil),
      documented_days_remaining: remaining,
      documented_quantity_remaining: (quantity_supplied * remaining / days_supplied if quantity_supplied && remaining && days_supplied),
      coverage_start: start_date, coverage_end: (start_date + days_supplied - 1 if start_date && days_supplied) }
  end
end
