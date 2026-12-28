class Consultation < ApplicationRecord
  include AccountOwnedLink
  belongs_to :account
  belongs_to :patient
  belongs_to :appointment, optional: true
  belongs_to :previous, class_name: "Consultation", optional: true
  has_one :correction, class_name: "Consultation", foreign_key: :previous_id
  account_owned_link :appointment
  validates :status, inclusion: { in: %w[draft completed] }
  validates :previous_id, uniqueness: true, allow_nil: true
  scope :current, -> { where.not(id: Consultation.where.not(previous_id: nil).select(:previous_id)) }
  validate do
    membership = ClinicMembership.active.find_by(account_id: account_id, user_id: author_id)
    errors.add(:author, "must be an authorized physician in this practice") unless membership&.allows?("physician", :encounters)
    if appointment && appointment.patient_id != patient_id
      errors.add(:appointment, "must belong to this patient")
    end
    if appointment && appointment.status.in?(%w[requested cancelled no_show])
      errors.add(:appointment, "must be scheduled or checked in for a consultation")
    end
    if appointment && occurred_at && !appointment.care_date_available?(occurred_at)
      errors.add(:occurred_at, "cannot precede the appointment date (local time)")
    end
    if previous
      errors.add(:correction_reason, "is required for an amendment") if correction_reason.blank?
      unless previous.account_id == account_id && previous.patient_id == patient_id && previous.appointment_id == appointment_id
        errors.add(:previous, "must be this patient's encounter at the same appointment")
      end
      errors.add(:previous, "has already been amended") if previous.correction
    end
    errors.add(:started_at, "cannot be in the future") if started_at && started_at > Time.current
    errors.add(:completed_at, "cannot be in the future") if completed_at && completed_at > Time.current
    errors.add(:completed_at, "cannot precede the start") if started_at && completed_at && completed_at < started_at
    errors.add(:occurred_at, "cannot be in the future") if occurred_at && occurred_at > Time.current
  end
  belongs_to :author, class_name: "User"
  account_owned_link :patient
  validates :occurred_at, :notes, presence: true
  attr_readonly :account_id, :patient_id, :author_id, :occurred_at, :notes

  def readonly?
    persisted?
  end

  before_update { throw :abort }
  before_destroy { throw :abort }
end
