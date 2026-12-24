class Appointment < ApplicationRecord
  include AccountOwnedLink
  STATUSES = %w[scheduled completed cancelled].freeze
  belongs_to :account
  belongs_to :patient
  account_owned_link :patient
  validates :starts_at, :practitioner, presence: true
  validates :status, inclusion: { in: STATUSES }
end
