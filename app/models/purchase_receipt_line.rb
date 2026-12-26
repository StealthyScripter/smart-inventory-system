class PurchaseReceiptLine < ApplicationRecord
  belongs_to :purchase_receipt
  belongs_to :purchase_order_item
  validates :quantity, numericality: { only_integer: true, greater_than: 0 }
  validate do
    errors.add(:purchase_order_item, "must match the receipt") unless purchase_order_item&.purchase_order_id == purchase_receipt&.purchase_order_id
    errors.add(:unit_cost, "must retain the ordered price") unless unit_cost == purchase_order_item&.unit_cost
  end
  def readonly?
    persisted?
  end
end
