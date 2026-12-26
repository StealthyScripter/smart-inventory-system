class BusinessExpense < ApplicationRecord
  belongs_to :account
  belongs_to :user
  belongs_to :supplier, optional: true
  has_many :business_expense_revisions, dependent: :restrict_with_error
  attr_accessor :change_reason, :recording_user
  attr_readonly :account_id, :user_id, :reference, :submission_token, :currency
  validates :reference, :submission_token, :expense_date, :description, :category, :currency, presence: true
  validates :description, :category, :payee, length: { maximum: 250 }
  validates :amount, numericality: { greater_than: 0, less_than: 100_000_000 }
  validate do
    raw = amount_before_type_cast
    errors.add(:amount, "must have at most two decimal places") unless (raw.is_a?(Numeric) ? raw.to_d.to_s("F") : raw.to_s).match?(/\A\d+(?:\.\d{1,2})?\z/)
    errors.add(:currency, "must match the business") unless currency == account&.currency
    if supplier && supplier.owner_account_id != account_id && supplier.merchant_account&.id != account_id
      errors.add(:supplier, "must belong to the business")
    end
    errors.add(:change_reason, "is required for corrections") if persisted? && changes_to_save.any? && change_reason.to_s.strip.blank?
  end
  after_save do
    business_expense_revisions.create!(user: recording_user || user, version: lock_version,
      snapshot: attributes.to_json, reason: change_reason.presence || "Initial entry")
    AuditLog.record!(actor: recording_user || user, auditable: self, action: "expense_recorded", details: { version: lock_version })
  end
  before_destroy { throw :abort }
end
