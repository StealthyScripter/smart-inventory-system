class OrderItem < ApplicationRecord
  FULFILLMENT_STATUSES = %w[pending processing packed partially_fulfilled shipped delivered cancelled].freeze
  TRANSITIONS = {
    "pending" => %w[processing cancelled],
    "processing" => %w[packed cancelled],
    "packed" => %w[shipped cancelled],
    "partially_fulfilled" => %w[shipped cancelled],
    "shipped" => %w[delivered],
    "delivered" => [],
    "cancelled" => []
  }.freeze

  belongs_to :order
  belongs_to :product
  belongs_to :supplier
  belongs_to :account, optional: true
  has_many :reviews, dependent: :restrict_with_error

  validates :quantity, numericality: { greater_than: 0 }
  validates :shipped_quantity, :cancelled_quantity, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validate do
    errors.add(:quantity, "cannot be exceeded") if quantity && shipped_quantity.to_i + cancelled_quantity.to_i > quantity
  end
  validates :unit_price, :total_amount, numericality: { greater_than_or_equal_to: 0 }
  validates :fulfillment_status, inclusion: { in: FULFILLMENT_STATUSES }
  validates :tracking_number, presence: true, if: -> { %w[shipped partially_fulfilled].include?(fulfillment_status) && tracking_carrier.present? }

  def transition_to!(new_status)
    new_status = new_status.to_s
    raise ArgumentError, "invalid fulfillment transition" unless TRANSITIONS.fetch(fulfillment_status).include?(new_status)

    assign_attributes(fulfillment_status: new_status)
    self.shipped_at ||= Time.current if new_status == "shipped"
    self.delivered_at ||= Time.current if new_status == "delivered"
    save!
  end
end
