class Property < ApplicationRecord
  belongs_to :account
  has_many :property_conditions, dependent: :restrict_with_error
  has_many :property_leases, dependent: :restrict_with_error
  has_many :maintenance_requests, dependent: :restrict_with_error
  has_many :tenants, dependent: :restrict_with_error
  before_validation(on: :create) { self.identifier ||= "PROP-#{SecureRandom.uuid}" }
  attr_readonly :account_id, :identifier
  validates :name, :identifier, presence: true
  validates :identifier, uniqueness: true
  validates :property_type, inclusion: { in: %w[house apartment unit commercial land other] }
  validates :occupancy_status, inclusion: { in: %w[occupied vacant unknown] }
  validates :name, :address, :responsible_person, :unit_number, length: { maximum: 500 }
  validates :notes, :description, length: { maximum: 10000 }
end
