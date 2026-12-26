class SalesTransaction < ApplicationRecord
  belongs_to :store_sale, optional: true
  belongs_to :product
  belongs_to :location
  belongs_to :user

  validates :quantity, :transaction_date, presence: true
  validates :quantity, numericality: { greater_than: 0 }
  validates :unit_price, :total_amount, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validate do
    if store_sale && (product&.merchant_account&.id != store_sale.account_id || location_id != store_sale.location_id || user_id != store_sale.user_id)
      errors.add(:store_sale, "must match product, location and recorder ownership")
    end
  end
  def readonly?
    persisted?
  end
end
