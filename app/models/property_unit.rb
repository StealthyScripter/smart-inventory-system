class PropertyUnit < ApplicationRecord
  include AccountOwnedLink
  belongs_to :account
  belongs_to :property
  account_owned_link :property
  attr_readonly :account_id, :property_id, :identifier, :default_unit
  before_validation(on: :create) { self.identifier ||= "UNIT-#{SecureRandom.uuid}" }
  validates :name, :identifier, presence: true
  validates :name, uniqueness: { scope: :property_id }, length: { maximum: 200 }
  validates :identifier, uniqueness: true
  validates :occupancy_status, inclusion: { in: %w[occupied vacant unknown] }
  validates :rental_amount, numericality: { greater_than_or_equal_to: 0, less_than: 10_000_000_000 }, allow_nil: true
  before_destroy { throw(:abort) }
  delegate :currency, to: :account
  delegate :property_type, :address, :archived?, to: :property

  def records(model)
    scope = model.where(account_id: account_id, property_id: property_id)
    scope.where(property_unit_id: default_unit? ? [id, nil] : id)
  end

  def tenants
    records(Tenant)
  end

  def property_leases
    records(PropertyLease)
  end

  def unit_number
    name
  end
end
