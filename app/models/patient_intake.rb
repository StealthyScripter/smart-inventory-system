class PatientIntake < ApplicationRecord
  include AccountOwnedLink
  belongs_to :account
  belongs_to :patient
  belongs_to :appointment
  belongs_to :recorder, class_name: "User"
  account_owned_link :patient
  account_owned_link :appointment
  validates :chief_complaint, :recorded_at, presence: true
  validates :intake_type, inclusion: { in: %w[reception triage] }
  validate do
    errors.add(:appointment, "must belong to this patient") if appointment && appointment.patient_id != patient_id
    errors.add(:recorded_at, "cannot be in the future") if recorded_at && recorded_at > Time.current
    if appointment && recorded_at && !appointment.care_date_available?(recorded_at)
      errors.add(:recorded_at, "cannot precede the appointment date (UTC)")
    end
  end
  def readonly?
    persisted?
  end
end
