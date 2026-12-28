require "rails_helper"

RSpec.describe "Approved Patient interface", type: :request do
  let!(:account) { Account.create!(name: "Fictional final clinic", account_type: "enterprise_merchant") }
  let!(:provider) { create_authenticated_user(role: "guest") }
  let!(:other_provider) { create_authenticated_user(role: "guest") }
  let!(:administrator) { create_authenticated_user(role: "guest") }
  let!(:patient) { Patient.create!(account: account, name: "Fictional Own Patient") }
  let!(:other_patient) { Patient.create!(account: account, name: "Fictional Other Patient") }
  before do
    provider.update!(first_name: "Fictional Own", last_name: "Physician")
    other_provider.update!(first_name: "Fictional Other", last_name: "Physician")
    [provider, other_provider].each { |user| ClinicMembership.create!(account: account, user: user, roles: ["physician"]) }
    ClinicMembership.create!(account: account, user: administrator, roles: ["administrator"])
    Appointment.create!(account: account, patient: patient, physician: provider, practitioner: provider.full_name, starts_at: Time.current.change(hour: 9))
    Appointment.create!(account: account, patient: other_patient, physician: other_provider, practitioner: other_provider.full_name, starts_at: Time.current.change(hour: 10))
  end
  def login(user)
    post "/patient/sign_in", params: { email: user.email, password: "password123" }
  end
  it "keeps appointment metrics in Reports and schedules on both operational dashboards" do
    [provider, administrator].each do |user|
      login(user)
      get patient_root_path
      follow_redirect! if user == administrator
      expect(response).to have_http_status(:ok)
      expect(response.body).to include(user == administrator ? "Appointments" : "Today's schedule", "/patient/reports")
      expect(response.body).not_to include("stat-card", "Appointment status (current month)", "Additional practice summaries")
    end
  end
  it "binds provider reports to their own activity and active organization's patients despite filter tampering" do
    stamp = 1.hour.ago
    %w[systolic_bp diastolic_bp].zip(%w[120 80]).each do |type, value|
      PatientObservation.create!(account: account, patient: patient, recorder: provider, measurement_type: type, value: value, unit: "mmHg", observed_at: stamp, source: "clinic")
    end
    login(provider)
    get "/patient/reports", params: { period: "all", physician_id: other_provider.id, patient_id: other_patient.id }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(patient.name, "My patients", "My completed visits", "120.0/80.0 mmHg")
    expect(response.body).not_to include(other_patient.name, other_provider.full_name)
    expect(Nokogiri::HTML(response.body).css(".stat-value").map(&:text)).to eq(%w[1 0 0])
    foreign = Account.create!(name: "Foreign final clinic", account_type: "enterprise_merchant")
    foreign_patient = Patient.create!(account: foreign, name: "Foreign final patient")
    ClinicMembership.create!(account: foreign, user: provider, roles: ["physician"])
    Appointment.create!(account: foreign, patient: foreign_patient, physician: provider, practitioner: provider.full_name, starts_at: Time.current)
    get "/patient/reports", params: { period: "all", account_id: foreign.id }
    expect(response.body).not_to include(foreign_patient.name)
  end
  it "keeps administrator Reports operational and denies lower privilege users" do
    login(administrator)
    get "/patient/reports"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Appointment status", "Clinic appointment activity")
    expect(response.body).not_to include("My patients", "Latest BP", "Latest weight", "Results awaiting review", "Provider performance")
    receptionist = create_authenticated_user(role: "guest")
    ClinicMembership.create!(account: account, user: receptionist, roles: ["receptionist"])
    login(receptionist)
    get "/patient/reports"
    expect(response).to have_http_status(:forbidden)
    expect(Appointment.count).to eq(2)
  end
  it "excludes clinical totals and provider comparisons from legacy administrator HTML and CSV reports" do
    login(administrator)
    [patient_analytics_path, patient_analytics_path(format: :csv)].each do |path|
      get path
      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include("Recorded observations", "Active treatment plans", "Completed consultations",
        "Incomplete consultations", "Outstanding documentation tasks", "Provider appointment workload")
      expect(response.body).to include("Appointment volume")
    end
  end

  it "counts only the actor's current consultations and leaves unmatched blood pressure unavailable" do
    [provider, other_provider].each do |author|
      Consultation.create!(account: account, patient: patient, author: author, occurred_at: 1.hour.ago, notes: "Fictional private note", status: "completed")
    end
    PatientObservation.create!(account: account, patient: patient, recorder: provider, measurement_type: "systolic_bp", value: "120", unit: "mmHg", observed_at: 1.hour.ago, source: "clinic")
    PatientObservation.create!(account: account, patient: patient, recorder: provider, measurement_type: "diastolic_bp", value: "80", unit: "mmHg", observed_at: 2.hours.ago, source: "clinic")
    login(provider)
    get "/patient/reports"
    cells = Nokogiri::HTML(response.body).css(".workspace-panel:last-child tbody tr").first.css("td").map(&:text)
    expect(cells[1]).to eq("1")
    expect(cells[3]).to eq("Unavailable")
    expect(response.body).not_to include("Fictional private note")
  end

  it "provides patient shortcuts and honest notifications without exposing unreleased or other identity records" do
    user = create_authenticated_user(role: "guest")
    PatientAccess.create!(account: account, patient: patient, user: user, active: true)
    post "/patient/portal/sign_in", params: { email: user.email, password: "password123" }
    get patient_care_root_path
    expect(response.body).to include("Schedule appointment", "Manage visits", "Medications", "Test results", "Your updates")
    expect(response.body).not_to include("stat-card", other_patient.name)
    get "/patient/portal/notifications", params: { patient_id: other_patient.id }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Messages &amp; notifications", "Messaging is not available")
    expect(response.body).not_to include(other_patient.name)
  end
end
