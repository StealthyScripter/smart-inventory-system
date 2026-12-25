class CartItem < ApplicationRecord
  belongs_to :cart
  belongs_to :product

  validates :quantity, numericality: { greater_than: 0, only_integer: true }
  validates :product_id, uniqueness: { scope: :cart_id }
  validate :product_must_be_public
  validate :same_shop

  def unit_price
    product.marketplace_listing&.current_price || product.selling_price
  end

  def total_amount
    quantity * unit_price.to_d
  end

  private

  def same_shop
    return unless cart && product
    return if product.supplier_id && !cart.products.where.not(supplier_id: product.supplier_id).exists?

    errors.add(:product, "must be from one shop. Finish or clear your current cart first.")
  end

  def product_must_be_public
    return if product&.publicly_listed?

    errors.add(:product, "must be publicly available")
  end
end
