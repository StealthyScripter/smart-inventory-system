class PatientAccess < ApplicationRecord
  include AccountOwnedLink
  belongs_to :account
  belongs_to :patient
  belongs_to :user
  account_owned_link :patient
  attr_readonly :account_id, :patient_id, :user_id
  validates :user_id, uniqueness: { scope: :account_id, conditions: -> { active } }, if: :active?
  validates :patient_id, uniqueness: { conditions: -> { active } }, if: :active?
  scope :active, -> { where(active: true) }
  generates_token_for :activation, expires_in: 2.days do
    [active, activated_at, invited_at, requires_existing_password, user.password_digest&.last(10)]
  end
end
