class ObservationReview < ApplicationRecord
  include AccountOwnedLink
  belongs_to :account
  belongs_to :patient
  belongs_to :patient_observation
  belongs_to :reviewer, class_name: "User"
  account_owned_link :patient
  account_owned_link :patient_observation
  validates :status, inclusion: { in: %w[verified rejected] }
  validate do
    errors.add(:patient_observation, "must be this patient's observation") if patient_observation && patient_observation.patient_id != patient_id
    membership = ClinicMembership.active.find_by(account_id: account_id, user_id: reviewer_id)
    errors.add(:reviewer, "must be an authorized physician") unless membership&.allows?("physician", :observations)
  end
  scope :latest, -> { where(id: ObservationReview.group(:patient_observation_id).select("MAX(id)")) }
  def readonly?
    persisted?
  end
end
