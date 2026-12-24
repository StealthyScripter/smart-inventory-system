class Property < ApplicationRecord
  belongs_to :account
  has_many :tenants, dependent: :restrict_with_error
  validates :name, presence: true
end
