class SupplierProduct < ApplicationRecord
  belongs_to :account
  belongs_to :supplier
  belongs_to :product
  validates :product_id, uniqueness: { scope: :supplier_id }
  before_validation { self.account_id ||= supplier&.owner_account_id || supplier&.merchant_account&.id }
  validate do
    owner = supplier&.owner_account_id || supplier&.merchant_account&.id
    errors.add(:base, "Supplier and product must belong to this business") unless owner && owner == account_id && product&.merchant_account&.id == account_id
  end
end
