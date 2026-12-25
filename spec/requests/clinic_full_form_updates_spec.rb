require "rails_helper"

RSpec.describe "Frozen clinic full-form updates", type: :request do
  let!(:account) { Account.create!(name: "Fictional UAT practice", account_type: "enterprise_merchant") }
  let!(:patient) { Patient.create!(account: account, name: "Fictional UAT patient") }
  let!(:staff) { create_authenticated_user(role: "guest") }

  before do
    ClinicMembership.create!(account: account, user: staff, roles: %w[physician billing])
    post "/patient/sign_in", params: { email: staff.email, password: "password123" }
    select_role("physician")
  end

  def select_role(role)
    patch "/patient/workspace", params: { membership_id: ClinicMembership.find_by!(account: account, user: staff).id, role: role }
  end

  it "saves a full treatment edit without reassigning the immutable patient" do
    plan = TreatmentPlan.create!(account: account, patient: patient, physician: staff, author: staff, title: "Fictional plan", start_date: Date.current, change_actor: staff)
    patch patient_treatment_plan_path(plan), params: { treatment_plan: { patient_id: patient.id.to_s, title: "Reviewed fictional plan", physician_id: staff.id.to_s, start_date: Date.current.to_s, status: "active", lock_version: plan.lock_version, change_reason: "Fictional clinical review" } }
    expect(response).to have_http_status(:see_other)
    expect(plan.reload.title).to eq("Reviewed fictional plan")
    expect(plan.patient).to eq(patient)
    expect(plan.clinical_revisions.count).to eq(2)
  end

  it "saves a full medication reconciliation with the original patient" do
    medication = MedicationRecord.create!(account: account, patient: patient, prescriber: staff, recorder: staff, name: "Fictional medicine", start_date: Date.current, change_actor: staff)
    patch patient_medication_record_path(medication), params: { medication_record: { patient_id: patient.id.to_s, name: medication.name, start_date: Date.current.to_s, prescriber_id: staff.id.to_s, status: "discontinued", lock_version: medication.lock_version, change_reason: "Fictional reconciliation" } }
    expect(response).to have_http_status(:see_other)
    expect(medication.reload.status).to eq("discontinued")
    expect(medication.clinical_revisions.count).to eq(2)
  end

  it "saves draft invoice and service forms with unchanged immutable identity fields" do
    select_role("billing")
    invoice = PatientInvoice.create!(account: account, patient: patient, recorder: staff, financial_actor: staff, invoice_date: Date.current, due_date: Date.current + 7, currency: "KES")
    patch patient_patient_invoice_path(invoice), params: { patient_invoice: { patient_id: patient.id.to_s, invoice_date: Date.current.to_s, due_date: (Date.current + 14).to_s, currency: "KES", lock_version: invoice.lock_version, financial_reason: "Fictional due date correction" } }
    expect(response).to have_http_status(:see_other)
    expect(invoice.reload.due_date).to eq(Date.current + 14)
    service = ClinicService.create!(account: account, identifier: "UAT-RECORD", name: "Fictional charge", price: 10, currency: "KES", effective_date: Date.current)
    patch patient_clinic_service_path(service), params: { clinic_service: { identifier: service.identifier, name: service.name, price: "12", currency: "KES", effective_date: Date.current.to_s } }
    expect(response).to have_http_status(:see_other)
    expect(service.reload.price).to eq(12)
  end

  it "rejects patient reassignment and preserves the record and revisions" do
    other = Patient.create!(account: account, name: "Fictional other UAT patient")
    plan = TreatmentPlan.create!(account: account, patient: patient, physician: staff, author: staff, title: "Fictional original", start_date: Date.current, change_actor: staff)
    patch patient_treatment_plan_path(plan), params: { treatment_plan: { patient_id: other.id.to_s, title: "Invalid reassignment", lock_version: plan.lock_version, change_reason: "Fictional invalid edit" } }
    expect(response).to have_http_status(:bad_request)
    expect(plan.reload.patient).to eq(patient)
    expect(plan.title).to eq("Fictional original")
    expect(plan.clinical_revisions.count).to eq(1)
  end
end
