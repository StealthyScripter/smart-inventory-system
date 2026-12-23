class TrackStockReservationExpiry < ActiveRecord::Migration[8.1]
  def change
    add_column :stock_reservations, :expires_at, :datetime
    add_column :stock_reservations, :release_reason, :string
  end
end
