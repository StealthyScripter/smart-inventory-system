class PurchaseReceipt < ApplicationRecord
  belongs_to :purchase_order
  belongs_to :account, optional: true
  belongs_to :location
  belongs_to :user
  has_many :purchase_receipt_lines, dependent: :restrict_with_error
  validates :reference, :submission_token, :request_fingerprint, :received_at, presence: true
  validate do
    errors.add(:account, "must match the purchase") unless account_id == purchase_order&.account_id
    errors.add(:location, "must belong to the purchase organization") unless location&.account_id == account_id
  end
  def readonly?
    persisted?
  end
end
