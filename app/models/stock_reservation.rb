class StockReservation < ApplicationRecord
  belongs_to :account
  belongs_to :stock_level
  belongs_to :user
  belongs_to :released_by, class_name: "User", optional: true

  after_create_commit :schedule_expiry, if: :expires_at?

  private

  def schedule_expiry
    ExpireStockReservationJob.set(wait_until: expires_at).perform_later(id)
  end
end
