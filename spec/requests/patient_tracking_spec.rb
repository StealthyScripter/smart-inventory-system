require "rails_helper"

RSpec.describe "Smart Patient MVP", type: :request do
  let(:owner) { create_authenticated_user(role: "supplier") }
  let!(:account) { Account.create_with_owner!(creator: owner, name: "Fictional Clinic", account_type: "enterprise_merchant") }
  let!(:profile) { MerchantProfile.create!(account: account, supplier: Supplier.create!(name: "Fictional Clinic"), display_name: "Fictional Clinic") }
  let!(:patient) { Patient.create!(account: account, name: "Fictional Person", date_of_birth: "2000-01-01") }
  let(:data) { { measurement_type: "weight", value: "75", unit: "kg", observed_at: "2026-01-01T10:00", source: "clinic", recorder_id: 999 } }
  let!(:clinical_grant) { ClinicMembership.create!(account: account, user: owner, roles: ["physician"]) }
  before { post "/patient/sign_in", params: { email: owner.email, password: "password123" } }

  it "renders dashboard, profile and tracking navigation and finds patient by identifier" do
    [patient_root_path, patient_patient_path(patient), patient_observations_path,
      patient_chart_path(patient, section: "flowsheets", record: "1"), new_patient_appointment_path(patient_id: patient.id)].each do |path|
      get path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Dashboard", "Profile")
      expect(response.body).to match(/patients/i)
      expect(response.headers["Cache-Control"]).to include("no-store")
    end
    get patient_patients_path, params: { q: patient.identifier }
    expect(response.body).to include(patient.name)
  end

  it "preselects the patient before rendering appointment and encounter forms" do
    [new_patient_appointment_path(patient_id: patient.id), new_patient_consultation_path(patient_id: patient.id)].each do |path|
      get path
      expect(response.body).to include("selected=\"selected\" value=\"#{patient.id}\"")
    end
  end

  it "stores attributed observations, corrections, filtered history, trends and CSV" do
    post patient_observations_path(patient_id: patient.id), params: { patient_observation: data }
    expect(response).to have_http_status(:see_other)
    original = PatientObservation.sole
    expect(original.recorder).to eq(owner)
    post patient_observations_path(patient_id: patient.id), params: { patient_observation: data.merge(value: "70", previous_id: original.id, correction_reason: "Transcription error") }
    expect(response).to have_http_status(:see_other)
    expect(original.reload.value).to eq("75")
    expect(PatientObservation.current.sole.value).to eq("70")
    post patient_observations_path(patient_id: patient.id), params: { patient_observation: data.merge(value: "69", observed_at: "2026-01-02T10:00") }
    get patient_observations_path(patient_id: patient.id)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("polyline", "Calculated values", "Transcription error", "Superseded by")
    get patient_observations_path(patient_id: patient.id, format: :csv, from: "2026-01-02", to: "2026-01-02", measurement_type: "weight")
    expect(response.media_type).to eq("text/csv")
    rows = CSV.parse(response.body, headers: true)
    expect(rows.size).to eq(1)
    expect(rows.first["value"]).to eq("69")
    get patient_observations_path(patient_id: patient.id, from: "invalid")
    expect(response).to redirect_to(patient_observations_path(patient_id: patient.id))
  end

  it "retains errors without persisting invalid values and rejects repeat corrections" do
    post patient_observations_path(patient_id: patient.id), params: { patient_observation: data.merge(value: "NaN") }
    expect(response).to have_http_status(:unprocessable_content)
    expect(PatientObservation.count).to eq(0)
    post patient_observations_path(patient_id: patient.id), params: { patient_observation: data }
    original = PatientObservation.sole
    post patient_observations_path(patient_id: patient.id), params: { patient_observation: data.merge(previous_id: original.id) }
    expect(response).to have_http_status(:unprocessable_content)
    expect(PatientObservation.count).to eq(1)
  end

  it "keeps patient and appointment edit audit history and immutable consultation author" do
    patch patient_patient_path(patient), params: { patient: { phone: "fictional contact", lock_version: patient.lock_version } }
    expect(patient.reload.phone).to eq("fictional contact")
    audit = AuditLog.where(auditable: patient).sole
    expect(audit.actor).to eq(owner)
    expect(audit.parsed_details["changes"]["phone"]).to eq([nil, "fictional contact"])
    post patient_consultations_path, params: { consultation: { patient_id: patient.id, occurred_at: "2026-01-01T10:00", notes: "Fictional encounter", author_id: 999 } }
    expect(Consultation.sole.author).to eq(owner)
  end

  it "rejects other organizations for profile, tracking, corrections and relationships" do
    outsider = create_authenticated_user(role: "supplier")
    other_account = Account.create_with_owner!(creator: outsider, name: "Other Clinic", account_type: "enterprise_merchant")
    other = Patient.create!(account: other_account, name: "Other Patient")
    [patient_patient_path(other), patient_observations_path(patient_id: other.id), patient_observations_path(patient_id: other.id, format: :csv)].each do |path|
      get path
      expect(response).to have_http_status(:not_found)
    end
    expect { post patient_observations_path(patient_id: other.id), params: { patient_observation: data } }.not_to change(PatientObservation, :count)
    expect(response).to have_http_status(:not_found)
    post patient_appointments_path, params: { appointment: { patient_id: other.id, starts_at: "2026-01-01T10:00", practitioner: "Example" } }
    expect(response).to have_http_status(:not_found)
    expect(Appointment.count).to eq(0)
    ClinicMembership.create!(account: other_account, user: outsider, roles: ["physician"])
    foreign_observation = PatientObservation.create!(account: other_account, patient: other, recorder: outsider,
      measurement_type: "weight", value: "50", unit: "kg", observed_at: 1.day.ago, source: "clinic")
    expect do
      post patient_observations_path(patient_id: patient.id), params: { patient_observation: data.merge(previous_id: foreign_observation.id, correction_reason: "Denied") }
    end.not_to change(PatientObservation, :count)
    expect(response).to have_http_status(:not_found)
    expect(foreign_observation.reload.value).to eq("50")
  end

  it "denies lower privilege, inactive membership, inactive organization and signed-out access" do
    member = account.account_memberships.find_by!(user: owner)
    member.update!(role: "viewer")
    clinical_grant.update!(active: false)
    get patient_root_path
    expect(response).to have_http_status(:forbidden)
    expect { post patient_observations_path(patient_id: patient.id), params: { patient_observation: data } }.not_to change(PatientObservation, :count)
    expect(response).to have_http_status(:forbidden)
    member.update!(role: "owner", active: false)
    get patient_patient_path(patient)
    expect(response).to have_http_status(:forbidden)
    member.update!(active: true)
    clinical_grant.update!(active: true)
    account.update!(status: "suspended")
    get patient_observations_path(patient_id: patient.id)
    expect(response).to have_http_status(:forbidden)
    delete logout_path
    get patient_root_path
    expect(response).to redirect_to("/patient/sign_in")
  end

  it "escapes spreadsheet formulas in exports" do
    post patient_observations_path(patient_id: patient.id), params: { patient_observation: data.merge(measurement_type: "symptoms", value: "=1+1", unit: "reported") }
    get patient_observations_path(patient_id: patient.id, format: :csv)
    expect(CSV.parse(response.body, headers: true).first["value"]).to eq("'=1+1")
  end
end
