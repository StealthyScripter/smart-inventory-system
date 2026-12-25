class TreatmentPlan < ApplicationRecord
  include ClinicalVersioned
  STATUSES = %w[draft active on_hold completed cancelled archived].freeze
  belongs_to :consultation, optional: true
  belongs_to :author, class_name: "User"
  belongs_to :physician, class_name: "User"
  has_many :treatment_goals, dependent: :restrict_with_error
  has_many :treatment_activities, dependent: :restrict_with_error
  has_many :treatment_feedbacks, dependent: :restrict_with_error
  has_many :medication_records, dependent: :restrict_with_error
  account_owned_link :consultation
  validates :title, :start_date, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :description, :clinical_notes, :patient_instructions, length: { maximum: 10000 }
  validate do
    errors.add(:end_date, "must follow the start date") if start_date && end_date && end_date < start_date
    errors.add(:review_date, "must follow the start date") if start_date && review_date && review_date < start_date
    grant = ClinicMembership.active.find_by(account_id: account_id, user_id: physician_id)
    errors.add(:physician, "must be an authorized physician in this practice") unless grant&.roles&.include?("physician")
  end
end
