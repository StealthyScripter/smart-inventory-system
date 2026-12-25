require "rails_helper"
RSpec.describe "Clinical measurement visibility", type: :request do
  let!(:account) { Account.create!(name: "Fictional visibility clinic", account_type: "enterprise_merchant") }
  let!(:patient) { Patient.create!(account: account, name: "Fictional Portal Patient") }
  let!(:other) { Patient.create!(account: account, name: "Fictional Other Patient") }
  let!(:doctor) { create_authenticated_user(role: "guest") }
  let!(:portal) { create_authenticated_user(role: "guest") }
  before do
    ClinicMembership.create!(account: account, user: doctor, roles: ["physician"])
    PatientAccess.create!(account: account, patient: patient, user: portal, active: true)
  end
  def sign_in(user, portal: false)
    post portal ? "/patient/portal/sign_in" : "/patient/sign_in", params: { email: user.email, password: "password123" }
  end
  def observation(patient_record = patient, **extra)
    PatientObservation.create!({ account: account, patient: patient_record, recorder: doctor,
      measurement_type: "weight", value: "70", unit: "kg", observed_at: 1.hour.ago, source: "clinic", notes: "Private internal note" }.merge(extra))
  end

  it "requires verification and explicit release, never exposes internal notes, and applies withdrawal immediately" do
    row = observation
    hidden = observation(other, value: "99")
    sign_in(doctor)
    post patient_clinical_releases_path, params: { patient_id: patient.id, record_type: "PatientObservation", record_id: row.id, decision: "released", reason: "Reviewed for patient" }
    expect(ClinicalRelease.count).to eq(0)
    post patient_observation_reviews_path, params: { patient_id: patient.id, observation_id: row.id, status: "verified", notes: "Private review notes" }
    post patient_clinical_releases_path, params: { patient_id: patient.id, record_type: "PatientObservation", record_id: row.id, decision: "released", reason: "Reviewed for patient" }
    expect(ClinicalRelease.sole.record).to eq(row)
    sign_in(portal, portal: true)
    get patient_care_observations_path(patient_id: other.id)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Weight", "70")
    expect(response.body).not_to include("Private internal note", "Private review notes", "99 kg")
    get patient_care_observations_path(format: :csv)
    expect(CSV.parse(response.body).size).to eq(2)
    expect(response.body).not_to include(hidden.id.to_s + ",weight,99", "Private internal note")
    sign_in(doctor)
    post patient_clinical_releases_path, params: { patient_id: patient.id, record_type: "PatientObservation", record_id: row.id, decision: "withdrawn", reason: "Visibility reconsidered" }
    sign_in(portal, portal: true)
    get patient_care_observations_path(format: :csv)
    expect(CSV.parse(response.body).size).to eq(1)
  end

  it "binds reports to the authenticated patient, denies clinician corrections and excludes unverified reports from calculations" do
    clinical = observation
    sign_in(portal, portal: true)
    post patient_care_observations_path, params: { patient_observation: { patient_id: other.id, recorder_id: doctor.id, account_id: -1,
      patient_reported: false, measurement_type: "weight", value: "80", unit: "kg", observed_at: 1.minute.ago, source: "clinic" } }
    expect(response).to have_http_status(:see_other)
    reported = PatientObservation.order(:id).last
    expect([reported.patient, reported.recorder, reported.patient_reported?, reported.source]).to eq([patient, portal, true, "patient-reported"])
    expect(PatientSummary.new(patient).values("weight")).to eq([70])
    get new_patient_care_observation_path(previous_id: clinical.id)
    expect(response).to have_http_status(:not_found)
    post patient_care_observations_path, params: { patient_observation: { measurement_type: "hba1c", value: "6", unit: "%", observed_at: 1.minute.ago } }
    expect(response).to have_http_status(:unprocessable_content)
    get patient_observations_path(patient_id: patient.id)
    expect(response).to have_http_status(:forbidden)
    sign_in(doctor)
    post patient_observation_reviews_path, params: { patient_id: patient.id, observation_id: reported.id, status: "verified" }
    expect(PatientSummary.new(patient).values("weight")).to contain_exactly(70, 80)
    get patient_measurement_catalog_path
    expect(response).to have_http_status(:ok)
  end

  it "exports every filtered record beyond the chart sample and history page" do
    405.times { |i| observation(value: (50+i%100).to_s, observed_at: (500-i).hours.ago) }
    sign_in(doctor)
    get patient_observations_path(patient_id: patient.id)
    expect(response.body).to include("Sampled", "of 405")
    get patient_observations_path(patient_id: patient.id, format: :csv, measurement_type: "weight")
    expect(CSV.parse(response.body).size).to eq(406)
    get patient_observations_path(patient_id: patient.id, format: :csv, measurement_type: "height")
    expect(CSV.parse(response.body).size).to eq(1)
  end
end
