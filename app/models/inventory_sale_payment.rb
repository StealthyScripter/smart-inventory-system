class InventorySalePayment < ApplicationRecord
  include InventoryTillRecord
  METHODS = %w[cash card mobile_money].freeze
  belongs_to :account
  belongs_to :location
  belongs_to :user
  belongs_to :store_sale
  belongs_to :inventory_till_session
  validates :payment_method, inclusion: { in: METHODS }
  validates :amount, :tendered, :change_given, numericality: { greater_than_or_equal_to: 0, less_than: 100_000_000 }
  validates :store_sale_id, uniqueness: true
  validates :request_fingerprint, presence: true
  validate do
    unless [store_sale&.account_id, inventory_till_session&.account_id, location&.account_id].all? { |id| id == account_id } &&
        store_sale&.location_id == location_id && store_sale&.user_id == user_id &&
        inventory_till_session&.location_id == location_id && inventory_till_session&.user_id == user_id
      errors.add(:base, "Payment must belong to this cashier, register and business")
    end
    errors.add(:amount, "must match the completed receipt") unless amount == store_sale&.total_amount
    if store_sale && inventory_till_session && store_sale.transaction_date < inventory_till_session.opened_at
      errors.add(:store_sale, "predates the register opening")
    end
    errors.add(:tendered, "does not reconcile") unless tendered && amount && change_given && tendered - change_given == amount
    errors.add(:change_given, "must be zero for non-cash payments") if payment_method != "cash" && change_given != 0
  end

  def readonly?
    persisted?
  end
end
