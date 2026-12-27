class ClinicMembership < ApplicationRecord
  ROLES = %w[physician receptionist triage billing administrator].freeze
  PERMISSIONS = {
    "physician" => %i[directory demographics appointments intake clinical_read observations encounters plans medications releases],
    "receptionist" => %i[directory demographics appointments intake],
    "triage" => %i[directory appointments intake vital_signs],
    "billing" => %i[directory billing],
    "administrator" => %i[directory demographics appointments vital_signs administration analytics billing]
  }.freeze
  belongs_to :account
  belongs_to :user
  scope :active, -> { where(active: true) }
  validates :user_id, uniqueness: { scope: :account_id }
  validate do
    errors.add(:roles, "must contain only explicit clinic roles") unless roles.is_a?(Array) && roles.any? && (roles - ROLES).empty? && roles.uniq == roles
    if persisted? && active_in_database && roles_in_database.include?("administrator") && (!active? || !roles.include?("administrator"))
      others = self.class.active.where(account_id: account_id).where.not(id: id).any? { |entry| entry.roles.include?("administrator") }
      errors.add(:base, "Keep an active practice administrator") unless others
    end
  end
  generates_token_for :activation, expires_in: 2.days do
    [active, activated_at, invited_at, requires_existing_password, user.password_digest&.last(10)]
  end

  def allows?(role, permission)
    active? && account.active? && roles.include?(role) && PERMISSIONS.fetch(role, []).include?(permission.to_sym)
  end
end
