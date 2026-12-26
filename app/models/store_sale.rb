class StoreSale < ApplicationRecord
  belongs_to :account
  belongs_to :user
  belongs_to :location
  belongs_to :merchant_customer, optional: true
  has_many :sales_transactions, dependent: :restrict_with_error
  validates :reference, :submission_token, :request_fingerprint, :currency, :transaction_date, presence: true
  validates :total_amount, numericality: { greater_than_or_equal_to: 0, less_than: 100_000_000 }
  validates :customer_name, length: { maximum: 200 }
  validate do
    errors.add(:location, "must belong to the business") unless location&.account_id == account_id
    errors.add(:merchant_customer, "must belong to the business") if merchant_customer && merchant_customer.account_id != account_id
    errors.add(:currency, "must match the business") unless currency == account&.currency
  end
  def readonly?
    persisted?
  end
end
