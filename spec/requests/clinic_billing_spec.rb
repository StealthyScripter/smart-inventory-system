require "rails_helper"
RSpec.describe "Manual clinic billing", type: :request do
  let!(:account) { Account.create!(name: "Fictional billing clinic", account_type: "enterprise_merchant") }
  let!(:patient) { Patient.create!(account: account, name: "Fictional Billing Patient") }
  let!(:staff) { create_authenticated_user(role: "guest") }
  before do
    ClinicMembership.create!(account: account, user: staff, roles: ["billing"])
    post "/patient/sign_in", params: { email: staff.email, password: "password123" }
  end
  def draft
    @draft ||= PatientInvoice.create!(account: account, patient: patient, recorder: staff, financial_actor: staff,
      currency: "USD", invoice_date: Date.current, due_date: Date.current + 30, discount: "1.00", tax_rate: "5", internal_notes: "Internal financial note")
  end
  def issued
    draft.patient_invoice_lines.create!(description: "Fictional service", quantity: "3", unit_price: "10.005")
    ClinicBilling.issue!(draft, actor: staff, reason: "Verified fictional charges")
  end
  def entry(invoice, type: "payment", amount: "10", token: SecureRandom.uuid, **extra)
    ClinicBilling.post!(invoice, actor: staff, attributes: { entry_type: type, amount: amount, entry_date: Date.current.to_s,
      submission_token: token, reason: "Fictional manual record" }.merge(extra))
  end

  it "snapshots catalog prices, rounds line and tax amounts, and freezes issued charges" do
    service = ClinicService.create!(account: account, identifier: "FIC-1", name: "Fictional consultation", price: "10", currency: "USD", effective_date: Date.current)
    get new_patient_patient_invoice_path(patient_id: patient.id)
    expect(response).to have_http_status(:ok)
    post patient_invoice_lines_path(patient_invoice_id: draft.id), params: { patient_invoice_line: { clinic_service_id: service.id, quantity: "2", unit_price: "1" } }
    expect(draft.patient_invoice_lines.sole.unit_price).to eq(10)
    service.update!(price: 50)
    post issue_patient_patient_invoice_path(draft), params: { reason: "Reviewed fictional invoice" }
    expect(draft.reload.total).to eq(BigDecimal("19.95"))
    expect(draft.patient_invoice_lines.sole.unit_price).to eq(10)
    post patient_invoice_lines_path(patient_invoice_id: draft.id), params: { patient_invoice_line: { description: "Invalid later charge", quantity: 1, unit_price: 1 } }
    expect(response).to have_http_status(:conflict)
    expect do
      PatientInvoice.transaction(requires_new: true) { PatientInvoice.where(id: draft.id).update_all(total: 1) }
    end.to raise_error(ActiveRecord::StatementInvalid, /immutable/)
    get patient_patient_invoice_path(draft)
    expect(response.body).to include("Outstanding balance", "Internal financial note")
  end

  it "documents partial payments, exact retries, refunds, credits and one auditable reversal" do
    invoice = issued
    expect(invoice.subtotal).to eq(BigDecimal("30.02"))
    expect(invoice.total).to eq(BigDecimal("30.47"))
    token = SecureRandom.uuid
    payment = entry(invoice, amount: "10", token: token)
    expect(entry(invoice, amount: "10", token: token)).to eq(payment)
    expect(invoice.balance).to eq(BigDecimal("20.47"))
    expect { entry(invoice, amount: "11", token: token) }.to raise_error(ClinicBilling::Invalid, /different/)
    entry(invoice, type: "refund", amount: "2")
    credit = entry(invoice, type: "credit", amount: "3")
    reversal = entry(invoice, type: "reversal", reversal_of_id: credit.id)
    expect(reversal.balance_effect).to eq(3)
    expect(invoice.cash_received).to eq(8)
    expect(invoice.balance).to eq(BigDecimal("22.47"))
    expect { entry(invoice, type: "reversal", reversal_of_id: credit.id) }.to raise_error(ClinicBilling::Invalid, /reversed/)
    expect { entry(invoice, type: "refund", amount: "9") }.to raise_error(ClinicBilling::Invalid, /Refund/)
    expect { entry(invoice, amount: "30") }.to raise_error(ClinicBilling::Invalid, /balance/)
    expect { payment.update!(amount: 1) }.to raise_error(ActiveRecord::ReadOnlyRecord)
    expect(PatientFinancialEntry.count).to eq(4)
    entry(invoice, amount: "22.47")
    expect(invoice.display_status).to eq("paid")
  end

  it "restricts staff roles, organization records and patient statements" do
    invoice = issued
    portal = create_authenticated_user(role: "guest")
    PatientAccess.create!(account: account, patient: patient, user: portal, active: true)
    other = Patient.create!(account: account, name: "Fictional unrelated debtor")
    other_invoice = PatientInvoice.create!(account: account, patient: other, recorder: staff, financial_actor: staff, currency: "USD", invoice_date: Date.current, due_date: Date.current)
    post "/patient/portal/sign_in", params: { email: portal.email, password: "password123" }
    get patient_care_billing_path(invoice)
    expect(response.body).to include(invoice.identifier)
    expect(response.body).not_to include("Internal financial note")
    get patient_care_billing_path(other_invoice)
    expect(response).to have_http_status(:not_found)
    get patient_patient_invoices_path
    expect(response).to have_http_status(:forbidden)
    physician = create_authenticated_user(role: "guest")
    ClinicMembership.create!(account: account, user: physician, roles: ["physician"])
    post "/patient/sign_in", params: { email: physician.email, password: "password123" }
    get patient_patient_invoices_path
    expect(response).to have_http_status(:forbidden)
  end
end
