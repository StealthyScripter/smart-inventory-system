class StockMovement < ApplicationRecord
  belongs_to :product
  belongs_to :unit_conversion, optional: true
  belongs_to :source_location, class_name: "Location", optional: true
  belongs_to :destination_location, class_name: "Location", optional: true
  belongs_to :reference, polymorphic: true, optional: true
  belongs_to :user
  belongs_to :account, optional: true

  validates :movement_type, :quantity, :movement_date, presence: true
  validates :quantity, numericality: { greater_than: 0 }

  def signed_quantity
    return if balance_before.nil? || balance_after.nil?

    balance_after - balance_before
  end

  enum :movement_type, {
    receipt: "receipt",
    issue: "issue",
    sale: "sale",
    purchase: "purchase",
    transfer: "transfer",
    adjustment: "adjustment",
    return: "return"
  }
end
