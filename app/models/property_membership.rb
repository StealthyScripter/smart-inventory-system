class PropertyMembership < ApplicationRecord
  belongs_to :account
  belongs_to :user
  scope :active, -> { where(active: true) }
  validates :user_id, uniqueness: { scope: :account_id }
  generates_token_for :activation, expires_in: 2.days do
    [active, invited_at, activated_at, requires_existing_password, user.password_digest&.last(10)]
  end
  validate do
    if persisted? && active_in_database && !active? && !self.class.active.where(account_id: account_id).where.not(id: id).exists?
      errors.add(:base, "Keep at least one active Property Manager")
    end
  end
end
