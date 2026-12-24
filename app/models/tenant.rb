class Tenant < ApplicationRecord
  include AccountOwnedLink
  belongs_to :account
  belongs_to :property
  has_many :rent_entries, dependent: :restrict_with_error
  account_owned_link :property
  validates :name, presence: true
  validate :preserve_property_history

  private

  def preserve_property_history
    errors.add(:property, "cannot change after rent is recorded; create a new tenancy") if persisted? && will_save_change_to_property_id? && rent_entries.exists?
  end
end
