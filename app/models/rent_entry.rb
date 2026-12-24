class RentEntry < ApplicationRecord
  include AccountOwnedLink
  belongs_to :account
  belongs_to :tenant
  account_owned_link :tenant
  before_validation { self.period = period.beginning_of_month if period }
  validates :period, presence: true, uniqueness: { scope: :tenant_id }
  validates :amount_due, numericality: { greater_than_or_equal_to: 0, less_than: 10_000_000_000 }
  validates :amount_paid, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: :amount_due }

  validate do
    if persisted? && (will_save_change_to_tenant_id? || will_save_change_to_period?)
      errors.add(:base, "Tenant and rent period cannot change after recording")
    end
  end

  def balance
    amount_due - amount_paid
  end
end
