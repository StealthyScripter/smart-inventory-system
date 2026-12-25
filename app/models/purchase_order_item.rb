class PurchaseOrderItem < ApplicationRecord
  belongs_to :purchase_order
  belongs_to :product

  validates :quantity, numericality: { greater_than: 0, only_integer: true, less_than_or_equal_to: 2_147_483_647 }
  before_validation { self.total_cost = quantity.to_i * unit_cost if quantity && unit_cost }
  validates :unit_cost, presence: true, on: :create
  validate do
    if product && purchase_order && product.supplier_id != purchase_order.supplier_id
      errors.add(:product, "must belong to the selected supplier")
    end
    if product && purchase_order && product.merchant_account&.id != purchase_order.account_id
      errors.add(:product, "must belong to the purchase organization")
    end
    if new_record? && purchase_order&.persisted? && purchase_order.status != "pending"
      errors.add(:base, "Ordered line items cannot be changed")
    end
  end
  before_update { throw :abort unless purchase_order.status == "pending" }
  before_destroy { throw :abort }

  validates :unit_cost, :total_cost, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
end
