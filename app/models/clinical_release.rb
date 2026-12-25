class ClinicalRelease < ApplicationRecord
  include AccountOwnedLink
  belongs_to :account
  belongs_to :patient
  belongs_to :record, polymorphic: true
  belongs_to :actor, class_name: "User"
  account_owned_link :patient
  before_validation { self.record_version = record.lock_version if record.respond_to?(:lock_version) }
  validates :reason, presence: true, length: { maximum: 2000 }
  validates :decision, inclusion: { in: %w[released withdrawn] }
  validates :record_type, inclusion: { in: %w[PatientObservation Consultation TreatmentPlan MedicationRecord] }
  validate do
    if record && (record.account_id != account_id || record.patient_id != patient_id)
      errors.add(:record, "must belong to this patient and organization")
    end
    membership = ClinicMembership.active.find_by(account_id: account_id, user_id: actor_id)
    errors.add(:actor, "must be an authorized physician") unless membership&.allows?("physician", :releases)
    if decision == "released" && record.is_a?(PatientObservation) && record.verification_status != "verified"
      errors.add(:record, "must be verified before release")
    end
    if decision == "released" && record.respond_to?(:status) && record.status == "draft"
      errors.add(:record, "must be finalized before release")
    end
  end
  scope :latest, -> { where(id: ClinicalRelease.group(:record_type, :record_id).select("MAX(id)")) }
  scope :released, -> { latest.where(decision: "released") }
  def readonly?
    persisted?
  end
end
