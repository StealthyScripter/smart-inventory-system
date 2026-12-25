class TreatmentGoal < ApplicationRecord
  include ClinicalVersioned
  belongs_to :treatment_plan
  belongs_to :baseline_observation, class_name: "PatientObservation", optional: true
  account_owned_link :treatment_plan
  account_owned_link :baseline_observation
  validates :description, :start_date, presence: true
  validates :direction, inclusion: { in: %w[qualitative increase decrease range maintain] }
  validates :status, inclusion: { in: %w[active achieved on_hold cancelled] }
  validate do
    errors.add(:target_date, "must follow start") if start_date && target_date && target_date < start_date
    unless direction == "qualitative"
      errors.add(:measurement_type, "must be numeric") unless PatientMeasurements::NUMERIC.key?(measurement_type)
      errors.add(:unit, "must be the canonical measurement unit") unless unit == PatientMeasurements.unit(measurement_type)
      errors.add(:baseline_value, "is required") if baseline_value.nil?
      errors.add(:target_value, "or a target range is required") if target_value.nil? && (target_minimum.nil? || target_maximum.nil?)
      errors.add(:target_maximum, "must be at least the minimum") if target_minimum && target_maximum && target_maximum < target_minimum
    end
    if baseline_observation && (baseline_observation.patient_id != patient_id || baseline_observation.measurement_type != measurement_type || baseline_observation.normalized_unit != unit || baseline_observation.numeric_value != baseline_value)
      errors.add(:baseline_observation, "must match this patient's type, canonical unit and baseline value")
    end
  end

  def progress(observations: nil)
    return { value: nil, percentage: nil } if direction == "qualitative"
    rows = (observations || patient.patient_observations.current.calculable).where(measurement_type: measurement_type).where(observed_at: start_date.beginning_of_day..).order(:observed_at, :id).to_a
    row = rows.reverse.find { |r| r.normalized_unit == unit && r.numeric_value }
    return { value: nil, percentage: nil } unless row
    value = row.numeric_value
    target = target_value || (value < target_minimum ? target_minimum : value > target_maximum ? target_maximum : value)
    percentage = if target_minimum && target_maximum && value.between?(target_minimum, target_maximum)
      100
    elsif baseline_value && target && target != baseline_value
      [[(value - baseline_value) / (target - baseline_value) * 100, 0].max, 100].min
    end
    { value: value, percentage: percentage, observation: row }
  end
end
