class InventoryTillSession < ApplicationRecord
  include InventoryTillRecord
  belongs_to :account
  belongs_to :location
  belongs_to :user
  has_one :inventory_till_count
  has_many :inventory_sale_payments

  scope :open_sessions, -> { where.not(id: InventoryTillCount.select(:inventory_till_session_id)) }
  validates :opening_float, numericality: { greater_than_or_equal_to: 0, less_than: 100_000_000 }
  validates :opened_at, :submission_token, presence: true
  validates :submission_token, uniqueness: { scope: :account_id }
  validate { errors.add(:location, "must belong to the business") unless location&.account_id == account_id }

  def readonly?
    persisted?
  end

  def net_cash_sales
    inventory_sale_payments.where(payment_method: "cash").sum(:amount)
  end
end
