class ClinicalRevision < ApplicationRecord
  belongs_to :account
  belongs_to :patient
  belongs_to :record, polymorphic: true
  belongs_to :actor, class_name: "User"
  validates :snapshot, :reason, :version, presence: true
  def readonly?
    persisted?
  end
end
