class TreatmentFeedback < ApplicationRecord
  include AccountOwnedLink
  belongs_to :account
  belongs_to :patient
  belongs_to :treatment_plan
  belongs_to :author, class_name: "User"
  account_owned_link :patient
  account_owned_link :treatment_plan
  validates :body, presence: true, length: { maximum: 5000 }
  validate do
    errors.add(:treatment_plan, "must be your released plan") unless treatment_plan&.patient_id == patient_id && treatment_plan.released_to_patient?
    errors.add(:author, "must have active patient access") unless PatientAccess.active.exists?(account_id: account_id, patient_id: patient_id, user_id: author_id)
  end
  def readonly?
    persisted?
  end
end
