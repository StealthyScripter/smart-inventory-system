require "rails_helper"
RSpec.describe "Merchant expenses", type: :request do
  let!(:owner) { create_authenticated_user(role: "supplier") }
  let!(:account) { Account.create_with_owner!(creator: owner, name: "Expense fixture", account_type: "enterprise_merchant") }
  let!(:profile) { MerchantProfile.create!(account: account, supplier: Supplier.create!(name: "Expense shop"), display_name: account.name) }
  let(:data) { { submission_token: SecureRandom.uuid, expense_date: Date.current.to_s, description: "Fictional electricity", category: "Utilities", amount: "25.50" } }
  before { login_as(owner) }
  it "records exactly one expense per retry and retains attributed correction snapshots" do
    original = data
    2.times { post merchant_expenses_path, params: { business_expense: original } }
    expense = BusinessExpense.sole
    expect(expense.amount).to eq(25.50)
    expect(expense.business_expense_revisions.count).to eq(1)
    post merchant_expenses_path, params: { business_expense: original.merge(amount: "20") }
    expect(response).to have_http_status(:conflict)
    patch merchant_expense_path(expense), params: { business_expense: { amount: "20", lock_version: 0 } }
    expect(response).to have_http_status(:unprocessable_content)
    patch merchant_expense_path(expense), params: { business_expense: { amount: "20", lock_version: 0, change_reason: "Corrected transcription" } }
    expect(expense.reload.amount).to eq(20)
    expect(expense.business_expense_revisions.count).to eq(2)
    expect(JSON.parse(expense.business_expense_revisions.first.snapshot)["amount"]).to eq("25.5")
    expect { expense.business_expense_revisions.first.update!(reason: "Changed") }.to raise_error(ActiveRecord::ReadOnlyRecord)
    patch merchant_expense_path(expense), params: { business_expense: { notes: "Stale", lock_version: 0, change_reason: "Another correction" } }
    expect(response).to have_http_status(:conflict)
    get merchant_expenses_path(category: "Utilities", from: Date.current.to_s, to: Date.current.to_s)
    expect(response.body).to include("20.00", expense.reference)
    expect(StoreSale.count).to eq(0)
    expect(StockMovement.count).to eq(0)
  end
  it "rejects invalid amounts, foreign records and lower-role changes" do
    ["0", "-2", "1.234", "NaN", "100000000"].each do |amount|
      post merchant_expenses_path, params: { business_expense: data.merge(amount: amount) }
      expect(response).to have_http_status(:unprocessable_content)
    end
    foreign = Account.create!(name: "Foreign expense", account_type: "enterprise_merchant")
    vendor = Supplier.create!(owner_account: foreign, name: "Foreign vendor")
    post merchant_expenses_path, params: { business_expense: data.merge(supplier_id: vendor.id) }
    expect(response).to have_http_status(:not_found)
    employee = create_authenticated_user(role: "guest")
    account.add_member!(employee, role: "employee")
    login_as(employee)
    post merchant_expenses_path, params: { business_expense: data }
    expect(response).to have_http_status(:forbidden)
    expect(BusinessExpense.count).to eq(0)
  end
end
