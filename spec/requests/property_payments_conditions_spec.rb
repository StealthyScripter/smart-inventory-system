require "rails_helper"
RSpec.describe "Property manual payments and historical conditions", type: :request do
  let!(:account) { Account.create!(name: "Fictional records workspace", account_type: "enterprise_merchant") }
  let!(:manager) { create_authenticated_user(role: "guest") }
  let!(:property) { Property.create!(account: account, name: "Fictional condition property") }
  let!(:tenant) { Tenant.create!(account: account, property: property, name: "Fictional records tenant") }
  let!(:resident) { create_authenticated_user(role: "guest") }
  before do
    PropertyMembership.create!(account: account, user: manager)
    TenantAccess.create!(account: account, tenant: tenant, user: resident, active: true)
    login(manager)
  end
  def login(user)
    post "/property/sign_in", params: { email: user.email, password: "password123" }
  end
  def photo
    file = Tempfile.new(["fictional-damage", ".png"])
    file.binmode
    file.write(Base64.decode64("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAusB9Y9Zl1sAAAAASUVORK5CYII="))
    file.rewind
    Rack::Test::UploadedFile.new(file.path, "image/png", original_filename: "fictional-damage.png")
  end
  it "retains exact manual receipts, safely retries and audits cumulative corrections without collection" do
    post property_rent_entries_path, params: { rent_entry: { tenant_id: tenant.id, period: Date.current, due_on: Date.current, amount_due: "500.00", amount_paid: "200.00", received_on: Date.current, payment_method: "Fictional cash", notes: "Private payment notes" } }
    expect(response).to have_http_status(:see_other)
    charge = RentEntry.sole
    expect(charge.balance).to eq(300)
    expect(charge.property_payment_events.sole.amount).to eq(200)
    token = SecureRandom.uuid
    data = { amount: "100.00", received_on: Date.current, payment_method: "Fictional cash", reason: "Fictional partial rent receipt", submission_token: token }
    2.times { post property_payment_events_path(rent_entry_id: charge.id), params: { property_payment_event: data } }
    expect(charge.reload.amount_paid).to eq(300)
    expect(charge.property_payment_events.count).to eq(2)
    post property_payment_events_path(rent_entry_id: charge.id), params: { property_payment_event: data.merge(amount: "101.00") }
    expect(charge.reload.amount_paid).to eq(300)
    old_version = charge.lock_version
    patch property_rent_entry_path(charge), params: { rent_entry: { amount_paid: "250", lock_version: old_version, received_on: Date.current, receipt_reason: "Corrected an erroneous receipt" } }
    expect(charge.reload.balance).to eq(250)
    expect(charge.property_payment_events.order(:id).last.amount).to eq(-50)
    expect(charge.property_payment_events.sum(:amount)).to eq(charge.amount_paid)
    patch property_rent_entry_path(charge), params: { rent_entry: { amount_paid: "100", lock_version: old_version, received_on: Date.current, receipt_reason: "Stale correction should fail" } }
    expect(response).to have_http_status(:conflict)
    expect(charge.reload.amount_paid).to eq(250)
    expect do
      PropertyPaymentEvent.transaction(requires_new: true) { charge.property_payment_events.update_all(amount: 1) }
    end.to raise_error(ActiveRecord::StatementInvalid, /append-only/)
    patch property_rent_entry_path(charge), params: { rent_entry: { amount_due: "450", lock_version: charge.lock_version, receipt_reason: "Correct documented initial charge" } }
    expect(charge.reload.balance).to eq(200)
    expect(AuditLog.where(auditable: charge).order(:id).last.parsed_details["reason"]).to eq("Correct documented initial charge")
    login(resident)
    get "/property/tenant/payments/#{charge.id}"
    expect(response.body).to include("250.0", "Fictional cash")
    expect(response.body).not_to include("Private payment notes", "Corrected an erroneous receipt")
    post property_payment_events_path(rent_entry_id: charge.id), params: { property_payment_event: data.merge(submission_token: SecureRandom.uuid) }
    expect(response).to have_http_status(:forbidden)
  end
  it "rejects overpayments, excessive precision, forged relationships and cross-tenant statements" do
    charge = RentEntry.create!(account: account, tenant: tenant, period: Date.current, amount_due: 100)
    post property_payment_events_path(rent_entry_id: charge.id), params: { property_payment_event: { amount: "101", received_on: Date.current, submission_token: SecureRandom.uuid, reason: "Invalid overpayment" } }
    expect(charge.reload.amount_paid).to eq(0)
    post property_rent_entries_path, params: { rent_entry: { tenant_id: tenant.id, period: Date.current, charge_type: "security_deposit", amount_due: "10.001", amount_paid: "0" } }
    expect(response).to have_http_status(:unprocessable_content)
    other = Tenant.create!(account: account, property: property, name: "Fictional other resident")
    other_charge = RentEntry.create!(account: account, tenant: other, period: Date.current, amount_due: 200)
    login(resident)
    get "/property/tenant/payments/#{other_charge.id}"
    expect(response).to have_http_status(:not_found)
  end
  it "records move-in/photos and immutable repair follow-ups with released tenant visibility" do
    params_record = { property_id: property.id, tenant_id: tenant.id, inspection_date: Date.current, record_type: "move_in", area: "Kitchen", item: "Fictional cupboard", condition: "damaged", description: "Fictional condition at move-in", damage_description: "Fictional scratch", internal_notes: "Private condition notes", released_to_tenants: "1", repair_status: "unresolved" }
    post property_conditions_path, params: { property_condition: params_record, files: [photo] }
    expect(response).to have_http_status(:see_other)
    original = PropertyCondition.sole
    document = original.property_documents.sole
    post property_conditions_path, params: { property_condition: params_record.merge(previous_id: original.id, follow_up_reason: "Fictional repair completed", repair_status: "repaired", condition: "good", description: "Fictional repair follow-up") }
    expect(PropertyCondition.count).to eq(2)
    expect(original.reload.condition).to eq("damaged")
    expect { original.update!(condition: "good") }.to raise_error(ActiveRecord::ReadOnlyRecord)
    expect do
      PropertyCondition.transaction(requires_new: true) { PropertyCondition.where(id: original.id).delete_all }
    end.to raise_error(ActiveRecord::StatementInvalid, /append-only/)
    login(resident)
    get "/property/tenant/conditions/#{original.id}"
    expect(response.body).to include("Fictional condition at move-in", "fictional-damage.png")
    expect(response.body).not_to include("Private condition notes")
    get property_document_path(document)
    expect(response).to have_http_status(:ok)
    other_user = create_authenticated_user(role: "guest")
    other = Tenant.create!(account: account, property: property, name: "Fictional other tenancy")
    TenantAccess.create!(account: account, tenant: other, user: other_user, active: true)
    login(other_user)
    get "/property/tenant/conditions/#{original.id}"
    expect(response).to have_http_status(:not_found)
    get property_document_path(document)
    expect(response).to have_http_status(:not_found)
  end
  it "keeps tenant-submitted damage reports bound to their tenancy and unreleased to others" do
    login(resident)
    post "/property/tenant/conditions", params: { property_condition: { property_id: -1, tenant_id: -1, inspection_date: Date.current, record_type: "move_in", area: "Living room", condition: "fair", description: "Fictional tenant damage report", tenant_reported: false, released_to_tenants: true, internal_notes: "Forged" }, files: [photo] }
    record = PropertyCondition.sole
    expect([record.tenant, record.property, record.reporter, record.tenant_reported?, record.released_to_tenants?, record.record_type]).to eq([tenant, property, resident, true, false, "damage"])
    get "/property/tenant/conditions/#{record.id}"
    expect(response).to have_http_status(:ok)
    expect(record.internal_notes).to be_nil
  end
end
