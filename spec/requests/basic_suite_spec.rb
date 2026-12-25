require "rails_helper"

RSpec.describe "Basic Property and Patient workspaces", type: :request do
  let(:owner) { create_authenticated_user(role: "supplier") }
  let!(:account) { Account.create_with_owner!(creator: owner, name: "Business", account_type: "enterprise_merchant") }
  let!(:profile) { MerchantProfile.create!(account: account, supplier: Supplier.create!(name: "Business"), display_name: "Business") }

  before do
    PropertyMembership.create!(account: account, user: owner)
    ClinicMembership.create!(account: account, user: owner, roles: ["physician"])
    post "/property/sign_in", params: { email: owner.email, password: "password123" }
  end

  it "creates and edits property, tenant and monthly rent with a remaining balance" do
    post property_properties_path, params: { property: { name: "House", address: "Town" } }
    property = Property.sole
    post property_tenants_path, params: { tenant: { property_id: property.id, name: "Resident", phone: "123" } }
    tenant = Tenant.sole
    post property_rent_entries_path, params: { rent_entry: { tenant_id: tenant.id, period: "2026-12-24", amount_due: "500", amount_paid: "200", received_on: Date.current, receipt_reason: "Fictional manual receipt" } }
    rent = RentEntry.sole
    expect(rent.period).to eq(Date.new(2026, 12, 1))
    expect(rent.balance).to eq(300)
    patch property_rent_entry_path(rent), params: { rent_entry: { amount_paid: "500", received_on: Date.current, receipt_reason: "Corrected cumulative receipt" } }
    expect(rent.reload.balance).to eq(0)
    post property_rent_entries_path, params: { rent_entry: { tenant_id: tenant.id, period: "2026-12-01", amount_due: "500", amount_paid: "0" } }
    expect(response).to have_http_status(:unprocessable_content)
    patch property_rent_entry_path(rent), params: { rent_entry: { amount_paid: "501" } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(rent.reload.amount_paid).to eq(500)
    [property_properties_path, property_tenants_path, property_rent_entries_path].each do |path|
      get path
      expect(response).to have_http_status(:ok)
    end
  end

  it "preserves the last actual owner even when another administrator remains" do
    administrator = create_authenticated_user(role: "supplier")
    account.add_member!(administrator, role: "admin")
    membership = account.account_memberships.find_by!(user: owner)
    patch merchant_member_path(membership), params: { account_membership: { role: "admin" } }
    expect(membership.reload.role).to eq("owner")
    delete merchant_member_path(membership)
    expect(membership.reload).to be_active
  end

  it "rejects a stale rent form instead of overwriting a newer payment" do
    property = Property.create!(account: account, name: "Home")
    tenant = Tenant.create!(account: account, property: property, name: "Resident")
    rent = RentEntry.create!(account: account, tenant: tenant, period: Date.current, amount_due: 500)
    old_version = rent.lock_version
    rent.update!(amount_paid: 300)
    patch property_rent_entry_path(rent), params: { rent_entry: { amount_paid: 100, lock_version: old_version } }
    expect(response).to have_http_status(:conflict)
    expect(rent.reload.amount_paid).to eq(300)
  end

  it "registers patients, reschedules and cancels appointments and retains authored notes" do
    post "/patient/sign_in", params: { email: owner.email, password: "password123" }
    post patient_patients_path, params: { patient: { name: "Example Patient", date_of_birth: "2000-01-01" } }
    patient = Patient.sole
    post patient_appointments_path, params: { appointment: { patient_id: patient.id, starts_at: "2026-12-25T09:00", practitioner: "Dr Example" } }
    appointment = Appointment.sole
    patch patient_appointment_path(appointment), params: { appointment: { starts_at: "2026-12-26T09:00", status: "cancelled" } }
    expect(appointment.reload.status).to eq("cancelled")
    expect(appointment.starts_at.day).to eq(26)
    post patient_consultations_path, params: { consultation: { patient_id: patient.id, occurred_at: "2026-12-24T09:00", notes: "Synthetic consultation", author_id: 999 } }
    note = Consultation.sole
    expect(note.author).to eq(owner)
    expect { note.update(notes: "Replacement") }.to raise_error(ActiveRecord::ReadonlyAttributeError)
    expect(note.reload.notes).to eq("Synthetic consultation")
    [patient_patients_path, patient_appointments_path, patient_consultations_path].each do |path|
      get path
      expect(response).to have_http_status(:ok)
    end
  end

  it "rejects another business's records, relationship IDs and forged account IDs" do
    outsider = Account.create!(name: "Outside", account_type: "enterprise_merchant")
    property = Property.create!(account: outsider, name: "Private house")
    patient = Patient.create!(account: outsider, name: "Private patient")
    get edit_property_property_path(property)
    expect(response).to have_http_status(:not_found)
    post property_tenants_path, params: { tenant: { property_id: property.id, name: "Invalid" } }
    expect(response).to have_http_status(:not_found)
    post "/patient/sign_in", params: { email: owner.email, password: "password123" }
    post patient_appointments_path, params: { appointment: { patient_id: patient.id, practitioner: "Other", starts_at: Time.current } }
    expect(response).to have_http_status(:not_found)
    post patient_consultations_path, params: { consultation: { patient_id: patient.id, notes: "Invalid", occurred_at: Time.current } }
    expect(response).to have_http_status(:not_found)
    expect([Tenant.count, Appointment.count, Consultation.count]).to eq([0, 0, 0])
    post "/property/sign_in", params: { email: owner.email, password: "password123" }
    post property_properties_path, params: { property: { name: "My house", account_id: outsider.id } }
    expect(Property.find_by!(name: "My house").account).to eq(account)
    post "/patient/sign_in", params: { email: owner.email, password: "password123" }
    get patient_patients_path
    expect(response.body).not_to include("Private patient")
    post "/property/sign_in", params: { email: owner.email, password: "password123" }
    get property_properties_path
    expect(response.body).not_to include("Private house")
  end

  it "denies lower privilege members and anonymous readers without writing records" do
    viewer = create_authenticated_user(role: "supplier")
    account.add_member!(viewer, role: "viewer")
    post "/patient/sign_in", params: { email: viewer.email, password: "password123" }
    get patient_patients_path
    expect(response).to have_http_status(:forbidden)
    post "/property/sign_in", params: { email: viewer.email, password: "password123" }
    post property_properties_path, params: { property: { name: "Denied" } }
    expect(response).to have_http_status(:forbidden)
    expect(Property.count).to eq(0)
    delete logout_path
    get patient_consultations_path
    expect(response).to redirect_to("/patient/sign_in")
  end

  it "renders all new and edit forms with scoped selectors and validates required fields" do
    [new_property_property_path, new_property_tenant_path, new_property_rent_entry_path, edit_business_path].each do |path|
      get path
      expect(response).to have_http_status(:ok)
    end
    post "/patient/sign_in", params: { email: owner.email, password: "password123" }
    [new_patient_patient_path, new_patient_appointment_path, new_patient_consultation_path].each do |path|
      get path
      expect(response).to have_http_status(:ok)
    end
    post patient_patients_path, params: { patient: { name: "" } }
    expect(response).to have_http_status(:unprocessable_content)
    post patient_appointments_path, params: { appointment: { practitioner: "Test" } }
    expect(response).to have_http_status(:unprocessable_content)
    patch business_path, params: { account: { name: "Renamed", currency: "KES" } }
    expect(account.reload.name).to eq("Renamed")
    expect(account.currency).to eq("USD")
  end

  it "exposes separate landing and sign-in pages and routes successful sign-in to the chosen app" do
    %w[inventory property patient].each do |product|
      get product_landing_path(product: product)
      expect(response.body).to include("Smart #{product.titleize}")
      get "/#{product}/sign_in"
      expect(response.body).to include("Smart #{product.titleize}")
    end
    post "/patient/sign_in", params: { email: owner.email, password: "password123" }
    expect(response).to redirect_to(patient_root_path)
    get company_path
    expect(response.body).to include("Smart Business Suite")
  end

  it "registers a new business through a product-specific form" do
    get "/property/sign_up"
    expect(response.body).to include('/property/sign_up')
    post "/property/sign_up", params: {
      user: { first_name: "New", last_name: "Owner", email: "property-owner@example.org", password: "password123", password_confirmation: "password123" },
      merchant: { shop_name: "New Property Business", currency: "KES" }
    }
    expect(response).to redirect_to(property_properties_path)
    follow_redirect!
    expect(response.body).to include("New Property Business")
  end
end
