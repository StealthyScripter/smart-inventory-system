class UnitConversion < ApplicationRecord
  belongs_to :product
  validates :name, :base_unit, :effective_on, presence: true
  validates :name, uniqueness: { scope: [:product_id, :effective_on], case_sensitive: false }
  validates :multiplier, numericality: { only_integer: true, in: 1..2_147_483_647 }
  normalizes :name, :base_unit, with: ->(value) { value.strip }
  validate :consistent_base

  def readonly?
    persisted?
  end

  def self.current
    where(effective_on: ..Date.current).order(effective_on: :desc, id: :desc)
      .to_a.uniq { |pack| [pack.product_id, pack.name.downcase] }
  end

  def label
    "#{name} (#{multiplier} #{base_unit})"
  end

  private

  def consistent_base
    existing = UnitConversion.where(product_id: product_id).pick(:base_unit)
    errors.add(:base_unit, "must remain #{existing}") if existing && existing != base_unit
  end
end
