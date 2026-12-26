class BusinessExpenseRevision < ApplicationRecord
  belongs_to :business_expense
  belongs_to :user
  def readonly?
    persisted?
  end
end
