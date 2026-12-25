class TreatmentActivity < ApplicationRecord
  include ClinicalVersioned
  belongs_to :treatment_plan
  belongs_to :medication_record, optional: true
  belongs_to :appointment, optional: true
  belongs_to :assignee, class_name: "User", optional: true
  account_owned_link :treatment_plan
  account_owned_link :medication_record
  account_owned_link :appointment
  validates :description, presence: true
  validates :activity_type, inclusion: { in: %w[intervention follow_up laboratory_monitoring medication education instruction task review] }
  validates :status, inclusion: { in: %w[pending in_progress completed cancelled] }
  validate do
    [medication_record, appointment].compact.each { |r| errors.add(:base, "Activity relationships must belong to this patient") if r.patient_id != patient_id }
    errors.add(:assignee, "must be clinic staff") if assignee && !ClinicMembership.active.exists?(account_id: account_id, user_id: assignee_id)
  end
end
