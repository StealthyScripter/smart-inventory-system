class StockReservation < ApplicationRecord
  belongs_to :account
  belongs_to :stock_level
  belongs_to :user
  belongs_to :released_by, class_name: "User", optional: true
end
