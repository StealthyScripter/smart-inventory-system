class StockCountLine < ApplicationRecord
  belongs_to :stock_count
  belongs_to :stock_level
  belongs_to :stock_movement, optional: true

  def variance
    observed - expected if observed
  end
end
