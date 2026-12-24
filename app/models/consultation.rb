class Consultation < ApplicationRecord
  include AccountOwnedLink
  belongs_to :account
  belongs_to :patient
  belongs_to :author, class_name: "User"
  account_owned_link :patient
  validates :occurred_at, :notes, presence: true
  attr_readonly :account_id, :patient_id, :author_id, :occurred_at, :notes

  before_update { throw :abort }
  before_destroy { throw :abort }
end
