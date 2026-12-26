class PurchaseOrder < ApplicationRecord
  STATUSES = %w[pending ordered partially_received received cancelled].freeze

  belongs_to :account, optional: true
  belongs_to :receiving_location, class_name: "Location", optional: true
  has_many :purchase_receipts, dependent: :restrict_with_error
  belongs_to :received_location, class_name: "Location", optional: true
  belongs_to :supplier
  belongs_to :user
  has_many :purchase_order_items, dependent: :destroy
  has_many :stock_movements, as: :reference, dependent: :nullify

  accepts_nested_attributes_for :purchase_order_items, reject_if: ->(attributes) { attributes["product_id"].blank? }
  before_validation :prepare_new_order, on: :create
  attr_readonly :account_id, :supplier_id, :user_id, :order_number, :order_date, :currency
  validates :currency, inclusion: { in: Account::CURRENCIES.keys }
  validate :valid_transition
  validate do
    ids = association(:purchase_order_items).target.map(&:product_id).compact
    errors.add(:base, "Choose each product only once") if new_record? && ids.uniq.size != ids.size
  end
  before_update do
    throw :abort if status_in_database.in?(%w[received cancelled]) && changes_to_save.any?
  end
  before_destroy { throw :abort }

  validates :order_number, :order_date, presence: true
  accepts_nested_attributes_for :purchase_order_items, reject_if: ->(attributes) { attributes["product_id"].blank? }
  before_validation :prepare_new_order, on: :create
  attr_readonly :account_id, :supplier_id, :user_id, :order_number, :order_date, :currency
  validates :currency, inclusion: { in: Account::CURRENCIES.keys }
  validate :valid_transition
  validate do
    ids = association(:purchase_order_items).target.map(&:product_id).compact
    errors.add(:base, "Choose each product only once") if new_record? && ids.uniq.size != ids.size
  end
  before_update do
    throw :abort if status_in_database.in?(%w[received cancelled]) && changes_to_save.any?
  end
  before_destroy { throw :abort }

  validates :order_number, uniqueness: true
  validates :status, inclusion: { in: STATUSES }
  validates :total_amount, numericality: { greater_than_or_equal_to: 0, less_than: 100_000_000 }

  def supplies_product?(product)
    product.supplier_id == supplier_id || SupplierProduct.exists?(account_id: account_id, supplier_id: supplier_id, product_id: product.id)
  end

  validate do
    if receiving_location && receiving_location.account_id != account_id
      errors.add(:receiving_location, "must belong to the purchase organization")
    end
  end

  private

  def prepare_new_order
    self.order_number ||= "PO-#{SecureRandom.uuid}"
    self.order_date ||= Date.current
    self.account ||= supplier&.merchant_account
    self.currency ||= account&.currency || "USD"
    self.receipt_token ||= SecureRandom.uuid
    lines = association(:purchase_order_items).target
    self.total_amount = lines.sum { |line| line.quantity.to_i * line.unit_cost.to_d } if lines.any?
  end

  def valid_transition
    return unless persisted? && will_save_change_to_status?
    transitions = { "pending" => %w[ordered cancelled], "ordered" => %w[partially_received received cancelled], "partially_received" => %w[received cancelled], "received" => [], "cancelled" => [] }
    errors.add(:status, "cannot change from #{status_in_database}") unless transitions.fetch(status_in_database).include?(status)
  end
end
