class ClinicService < ApplicationRecord
  CURRENCIES = %w[USD KES EUR GBP CAD AUD].freeze
  belongs_to :account
  validates :identifier, :name, :effective_date, presence: true
  validates :identifier, uniqueness: { scope: :account_id }
  validates :currency, inclusion: { in: CURRENCIES }
  validates :price, numericality: { greater_than_or_equal_to: 0, less_than: 1_000_000_000 }
  attr_readonly :account_id, :identifier
end
