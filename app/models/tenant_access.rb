class TenantAccess < ApplicationRecord
  include AccountOwnedLink
  belongs_to :account
  belongs_to :tenant
  belongs_to :user
  account_owned_link :tenant
  attr_readonly :account_id, :tenant_id, :user_id
  scope :active, -> { where(active: true) }
  validates :user_id, uniqueness: { scope: :tenant_id, conditions: -> { where(active: true) } }, if: :active?
  generates_token_for :activation, expires_in: 2.days do
    [active, invited_at, activated_at, requires_existing_password, user.password_digest&.last(10)]
  end
end
