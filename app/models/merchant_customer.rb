class MerchantCustomer < ApplicationRecord
  belongs_to :account
  belongs_to :platform_user, class_name: "User", optional: true
  attr_readonly :account_id
  before_validation { self.name = name.to_s.strip; self.email = email.to_s.strip.downcase.presence }
  validates :name, presence: true, length: { maximum: 200 }
  validates :phone, length: { maximum: 60 }
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_nil: true
  validates :email, uniqueness: { scope: :account_id }, allow_nil: true
  validates :address, :notes, length: { maximum: 5000 }
  validate do
    if platform_user_id && !Order.where(user_id: platform_user_id, id: OrderItem.where(supplier_id: account.merchant_profile&.supplier_id).select(:order_id)).exists?
      errors.add(:platform_user, "must be a customer of this business")
    end
  end
  before_destroy { throw :abort }
end
