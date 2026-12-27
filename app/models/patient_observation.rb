class PatientObservation < ApplicationRecord
  include AccountOwnedLink
  belongs_to :account
  belongs_to :patient
  belongs_to :recorder, class_name: "User"
  belongs_to :previous, class_name: "PatientObservation", optional: true
  belongs_to :consultation, optional: true
  belongs_to :appointment, optional: true
  belongs_to :medication_record, optional: true
  account_owned_link :medication_record
  has_one :correction, class_name: "PatientObservation", foreign_key: :previous_id
  has_many :observation_reviews, dependent: :restrict_with_error
  has_many :clinical_releases, as: :record, dependent: :restrict_with_error
  account_owned_link :patient
  account_owned_link :consultation
  account_owned_link :appointment
  before_destroy { throw(:abort) }
  before_validation :normalize_measurement
  validates :measurement_type, inclusion: { in: PatientMeasurements.types }
  validates :value, :unit, :observed_at, :source, :original_value, :original_unit, presence: true
  validates :value, length: { maximum: 2000 }
  validates :source, :reference_interval, :device_method, :specimen_type, length: { maximum: 200 }, allow_nil: true
  validates :notes, :collection_context, length: { maximum: 5000 }, allow_nil: true
  validates :previous_id, uniqueness: true, allow_nil: true
  validate :valid_context

  scope :current, -> { where.not(id: PatientObservation.where.not(previous_id: nil).select(:previous_id)) }
  scope :calculable, -> {
    rejected = ObservationReview.latest.where(status: "rejected").select(:patient_observation_id)
    verified = ObservationReview.latest.where(status: "verified").select(:patient_observation_id)
    where.not(id: rejected).where(patient_reported: false).or(where(id: verified))
  }

  def readonly?
    persisted?
  end

  def verification_status
    review = observation_reviews.max_by(&:id)
    review&.status || (patient_reported? ? "unverified" : "recorded")
  end

  def numeric_value
    return unless PatientMeasurements::NUMERIC.key?(measurement_type) && normalized_unit == PatientMeasurements.unit(measurement_type)
    number = BigDecimal(normalized_value.to_s, exception: false)
    number if number&.finite?
  end

  private

  def normalize_measurement
    self.original_value = value
    self.original_unit = unit
    self.normalized_value, self.normalized_unit, self.normalization_method = PatientMeasurements.normalize(measurement_type, value, unit)
  rescue ArgumentError => error
    errors.add(:value, error.message)
  end

  def valid_context
    errors.add(:observed_at, "cannot be in the future") if observed_at && observed_at > Time.current
    [consultation, appointment, medication_record].compact.each do |linked|
      errors.add(:base, "Linked visit must be this patient's record") unless linked.patient_id == patient_id
    end
    if patient_reported?
      errors.add(:recorder, "must have active access to this patient") unless PatientAccess.active.exists?(account_id: account_id, patient_id: patient_id, user_id: recorder_id) && account&.active?
      errors.add(:measurement_type, "is not available for patient reporting") unless PatientMeasurements::PATIENT_TYPES.include?(measurement_type)
    else
      membership = ClinicMembership.active.find_by(account_id: account_id, user_id: recorder_id)
      allowed = membership&.allows?("physician", :observations) || (PatientMeasurements::VITAL_TYPES.include?(measurement_type) && (membership&.allows?("triage", :vital_signs) || membership&.allows?("administrator", :vital_signs)))
      errors.add(:recorder, "must be authorized clinical staff in this practice") unless allowed
      if PatientReferenceRange.for(self) && !membership&.allows?("physician", :observations)
        errors.add(:reference_interval, "requires an authorized provider's source confirmation")
      end
    end
    return unless previous
    errors.add(:correction_reason, "is required") if correction_reason.blank?
    unless previous.patient_id == patient_id && previous.account_id == account_id
      errors.add(:previous, "must belong to the same patient and organization")
    end
    if patient_reported? && (!previous.patient_reported? || previous.recorder_id != recorder_id)
      errors.add(:previous, "must be your own patient-reported observation")
    end
    errors.add(:previous, "already has a correction") if previous.correction
  end
end
