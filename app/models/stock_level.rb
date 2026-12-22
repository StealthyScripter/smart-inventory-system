class StockLevel < ApplicationRecord
  belongs_to :product
  belongs_to :location
  belongs_to :account, optional: true

  validates :current_quantity, :reserved_quantity, numericality: { greater_than_or_equal_to: 0 }
  validates :product_id, uniqueness: { scope: :location_id }

  def available_quantity
    current_quantity - reserved_quantity
  end

  def self.value_by_currency(levels)
    levels.each_with_object(Hash.new(0)) do |level, totals|
      totals[level.product.currency] += level.current_quantity * level.product.unit_cost.to_d
    end
  end
end
