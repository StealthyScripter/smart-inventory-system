class ExpireStockReservationJob < ApplicationJob
  def perform(id)
    hold = StockReservation.find_by(id: id, released_at: nil)
    return unless hold&.expires_at && hold.expires_at <= Time.current

    level = hold.stock_level
    StockPosting.new(product: level.product, actor: nil).release!(level: level, reservation_id: id)
  end
end
