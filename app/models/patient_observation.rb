class PatientObservation < ApplicationRecord
  include AccountOwnedLink
  belongs_to :account
  belongs_to :patient
  belongs_to :recorder, class_name: "User"
  belongs_to :previous, class_name: "PatientObservation", optional: true
  has_one :correction, class_name: "PatientObservation", foreign_key: :previous_id
  account_owned_link :patient
  validates :measurement_type, inclusion: { in: PatientMeasurements.types }
  validates :value, :unit, :observed_at, :source, presence: true
  validates :value, length: { maximum: 2000 }
  validates :source, length: { maximum: 200 }
  validates :previous_id, uniqueness: true, allow_nil: true
  validate :valid_measurement
  before_update { throw :abort }
  before_destroy { throw :abort }

  scope :current, -> { where.not(id: PatientObservation.where.not(previous_id: nil).select(:previous_id)) }

  def readonly?
    persisted?
  end

  def numeric_value
    BigDecimal(value, exception: false) if PatientMeasurements::NUMERIC.key?(measurement_type)
  end

  private

  def valid_measurement
    errors.add(:unit, "must be #{PatientMeasurements.unit(measurement_type)}") unless unit == PatientMeasurements.unit(measurement_type)
    errors.add(:observed_at, "cannot be in the future") if observed_at && observed_at > Time.current
    if (definition = PatientMeasurements::NUMERIC[measurement_type])
      number = numeric_value
      unless number&.finite? && number.between?(definition[1], definition[2])
        errors.add(:value, "must be a finite number between #{definition[1]} and #{definition[2]}")
      end
    end
    return unless previous

    errors.add(:correction_reason, "is required") if correction_reason.blank?
    unless previous.patient_id == patient_id && previous.account_id == account_id && previous.measurement_type == measurement_type
      errors.add(:previous, "must be the same patient's measurement type")
    end
    errors.add(:previous, "already has a correction") if previous.correction
  end
end
