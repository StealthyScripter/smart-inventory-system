require "rails_helper"

RSpec.describe "Professional Property and Patient workspaces", type: :request do
  let!(:account) { Account.create!(name: "Fictional refinement clinic", account_type: "enterprise_merchant") }
  let!(:provider) { create_authenticated_user(role: "guest") }
  let!(:patient) { Patient.create!(account: account, name: "Fictional Seen Patient") }
  before { ClinicMembership.create!(account: account, user: provider, roles: ["physician"]) }

  it "includes historical encounters in My patients without equating bookings to clinical care" do
    Consultation.create!(account: account, patient: patient, author: provider, status: "completed", notes: "Fictional historical visit", occurred_at: 1.year.ago)
    booked = Patient.create!(account: account, name: "Fictional Booking Only")
    Appointment.create!(account: account, patient: booked, physician: provider, practitioner: "Fictional provider", status: "scheduled", starts_at: 1.day.from_now)
    foreign = Account.create!(name: "Foreign clinic", account_type: "enterprise_merchant")
    foreign_patient = Patient.create!(account: foreign, name: "Foreign patient")
    ClinicMembership.create!(account: foreign, user: provider, roles: ["physician"])
    Consultation.create!(account: foreign, patient: foreign_patient, author: provider, status: "completed", notes: "Foreign history", occurred_at: 1.year.ago)
    post "/patient/sign_in", params: { email: provider.email, password: "password123" }
    patch patient_workspace_path, params: { membership_id: provider.clinic_memberships.find_by!(account: account).id, role: "physician" }
    get patient_patients_path(scope: "mine")
    expect(response.body).to include(patient.name)
    expect(response.body).not_to include(booked.name, foreign_patient.name)
    get patient_patients_path
    expect(response.body).to include(patient.name, booked.name)
    expect(response.body).not_to include(foreign_patient.name)
  end

  it "uses EAT at local midnight without leaking its request timezone" do
    post "/patient/sign_in", params: { email: provider.email, password: "password123" }
    original_zone = Time.zone
    get patient_chart_path(patient, section: "flowsheets", record: 1)
    expect(response.body).to include("Africa/Nairobi")
    expect(Time.zone).to eq(original_zone)
    Time.use_zone("Africa/Nairobi") do
      appointment = Appointment.new(starts_at: Time.utc(2026, 1, 15, 20))
      expect(appointment.care_date_available?(Time.utc(2026, 1, 14, 21, 15))).to be(true)
      tomorrow = Appointment.new(starts_at: Time.utc(2026, 1, 15, 22))
      expect(tomorrow.care_date_available?(Time.utc(2026, 1, 15, 20))).to be(false)
    end
  end

  it "keeps administrator presentation shared and clinical catalog access restricted" do
    admin = create_authenticated_user(role: "guest")
    ClinicMembership.create!(account: account, user: admin, roles: ["administrator"])
    post "/patient/sign_in", params: { email: admin.email, password: "password123" }
    get patient_root_path
    expect(response).to redirect_to(patient_appointments_path)
    get patient_reception_path
    expect(response.body).to include("Register patient", "Add appointment", "Check in", "Queue")
    get patient_chart_path(patient, section: "results")
    expect(response).to have_http_status(:forbidden)
    get patient_help_path
    expect(response).to have_http_status(:ok)
  end

  it "lets tenants use their profile and help without manager data or invitations" do
    user = create_authenticated_user(role: "guest")
    property = Property.create!(account: account, name: "Fictional Home")
    tenant = Tenant.create!(account: account, property: property, name: "Fictional Resident")
    TenantAccess.create!(account: account, tenant: tenant, user: user, active: true)
    post "/property/sign_in", params: { email: user.email, password: "password123" }
    get property_profile_path
    expect(response.body).to include("Fictional Home", "Help and FAQ")
    expect(response.body).not_to include("Invite Property Manager", "Choose workspace", "Switch organization")
    get property_help_path
    expect(response).to have_http_status(:ok)
    get property_projects_path
    expect(response).to have_http_status(:forbidden)
  end
  it "opens a tenant detail rather than treating its id as the tenant-home format" do
    manager = create_authenticated_user(role: "guest")
    PropertyMembership.create!(account: account, user: manager)
    property = Property.create!(account: account, name: "Fictional detail home")
    tenant = Tenant.create!(account: account, property: property, name: "Fictional Detail Resident", phone: "555-0109")
    post "/property/sign_in", params: { email: manager.email, password: "password123" }
    get property_unit_workspace_path(property, section: "tenants")
    href = Nokogiri::HTML(response.body).css("a").find { |link| link.text == tenant.name }["href"]
    expect(href.split("?").first).to eq("/property/tenants/#{tenant.id}")
    get href
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(tenant.name, tenant.phone, property.name)
  end
end
