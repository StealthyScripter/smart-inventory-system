class InventoryTillCount < ApplicationRecord
  include InventoryTillRecord
  belongs_to :account
  belongs_to :location
  belongs_to :user
  belongs_to :inventory_till_session
  validates :inventory_till_session_id, uniqueness: true
  validates :submission_token, :counted_at, presence: true
  validates :cash_added, :cash_removed, :counted_cash, :net_cash_sales, numericality: { greater_than_or_equal_to: 0, less_than: 100_000_000 }
  validates :notes, length: { maximum: 2000 }
  validate do
    session = inventory_till_session
    errors.add(:base, "Count must belong to this cashier and register") unless session &&
      [session.account_id, session.location_id, session.user_id] == [account_id, location_id, user_id]
    if session && [cash_added, cash_removed, net_cash_sales, expected_cash, counted_cash, variance].all?
      errors.add(:expected_cash, "does not reconcile") unless expected_cash == session.opening_float + net_cash_sales + cash_added - cash_removed
      errors.add(:variance, "does not reconcile") unless variance == counted_cash - expected_cash
    end
  end

  def readonly?
    persisted?
  end

  def status
    variance.zero? ? "Balanced" : variance.negative? ? "Shortage" : "Overage"
  end
end
