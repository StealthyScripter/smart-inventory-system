class Cart < ApplicationRecord
  STATUSES = %w[active checked_out].freeze

  belongs_to :user
  belongs_to :customer_account, class_name: "Account", optional: true
  has_many :cart_items, dependent: :destroy
  has_many :products, through: :cart_items

  validates :status, inclusion: { in: STATUSES }

  def total_amount
    cart_items.includes(product: :marketplace_listing).sum(&:total_amount)
  end

  def currency
    cart_items.first&.product&.currency || "USD"
  end
end
