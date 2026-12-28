class Appointment < ApplicationRecord
  include AccountOwnedLink
  STATUSES = %w[requested scheduled checked_in in_triage ready in_consultation completed cancelled no_show].freeze
  CARE_STATUSES = %w[checked_in in_triage ready in_consultation completed].freeze
  belongs_to :account
  belongs_to :physician, class_name: "User", optional: true
  belongs_to :requested_by, class_name: "User", optional: true
  belongs_to :follow_up_of, class_name: "Appointment", optional: true
  has_many :patient_intakes, dependent: :restrict_with_error
  has_many :consultations, dependent: :restrict_with_error
  belongs_to :patient
  account_owned_link :patient
  attr_readonly :account_id
  TRANSITIONS = {
    "requested" => %w[scheduled cancelled], "scheduled" => %w[checked_in completed cancelled no_show],
    "checked_in" => %w[in_triage ready in_consultation completed cancelled], "in_triage" => %w[ready in_consultation cancelled],
    "ready" => %w[in_consultation completed cancelled], "in_consultation" => %w[completed cancelled],
    "completed" => [], "cancelled" => [], "no_show" => []
  }.freeze
  before_validation do
    self.practitioner = physician.full_name if physician && (will_save_change_to_physician_id? || practitioner.blank?)
    self.checked_in_at ||= Time.current if will_save_change_to_status? && status == "checked_in"
    self.ready_at ||= Time.current if will_save_change_to_status? && status == "ready"
  end
  validate do
    if starts_at && (new_record? || will_save_change_to_status? || will_save_change_to_starts_at?)
      errors.add(:status, "cannot advance care before the appointment date (local time)") if CARE_STATUSES.include?(status) && !care_date_available?
      errors.add(:status, "cannot record a no-show before the scheduled time") if status == "no_show" && starts_at > Time.current
    end
    if physician_id && (new_record? || will_save_change_to_physician_id?)
      membership = ClinicMembership.active.find_by(account_id: account_id, user_id: physician_id)
      errors.add(:physician, "must be an authorized practice physician") unless membership&.roles&.include?("physician")
    end
    if follow_up_of && (follow_up_of.patient_id != patient_id || follow_up_of.account_id != account_id)
      errors.add(:follow_up_of, "must be the same patient's appointment")
    end
    if persisted? && will_save_change_to_status? && !TRANSITIONS.fetch(status_in_database).include?(status)
      errors.add(:status, "cannot change from #{status_in_database}")
    end
    if persisted? && status_in_database.in?(%w[completed cancelled no_show]) && changes_to_save.any?
      errors.add(:base, "Terminal appointments are retained; schedule a new appointment")
    end
    if persisted? && will_save_change_to_patient_id? && (patient_intakes.exists? || consultations.exists?)
      errors.add(:patient, "cannot change after intake or consultation")
    end
  end
  validates :starts_at, :practitioner, presence: true
  validates :status, inclusion: { in: STATUSES }

  def care_date_available?(at = Time.current)
    starts_at.present? && at.present? && at.in_time_zone.to_date >= starts_at.in_time_zone.to_date
  end
end
