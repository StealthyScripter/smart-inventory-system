class Property < ApplicationRecord
  belongs_to :account
  has_many :property_units, dependent: :restrict_with_error
  after_create :create_default_rental_unit!
  after_update do
    if saved_change_to_occupancy_status? && property_units.count == 1
      default_rental_unit.update!(occupancy_status: occupancy_status)
    end
  end

  def default_rental_unit
    property_units.find_by!(default_unit: true)
  end

  def create_default_rental_unit!
    property_units.create!(account: account, name: unit_number.presence || "Whole property", occupancy_status: occupancy_status, default_unit: true, standalone: true)
  end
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
