class Payment < ApplicationRecord
  STATUSES = %w[pending authorized paid failed refunded].freeze
  PROVIDERS = %w[manual stripe].freeze

  belongs_to :order

  validates :provider, inclusion: { in: PROVIDERS }
  validates :status, inclusion: { in: STATUSES }
  validates :amount, numericality: { greater_than: 0 }
  validates :currency, inclusion: { in: Account::CURRENCIES.keys }
  validate :match_order_currency, on: :create

  def paid?
    status == "paid"
  end

  private

  def match_order_currency
    errors.add(:currency, "must match the order") if order && currency != order.currency
  end
end
