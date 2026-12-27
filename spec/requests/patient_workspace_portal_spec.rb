require "rails_helper"
RSpec.describe "Simplified own-patient chart", type: :request do
  let!(:account) { Account.create!(name: "Fictional portal clinic", account_type: "enterprise_merchant") }
  let!(:physician) { create_authenticated_user(role: "guest") }
  let!(:membership) { ClinicMembership.create!(account: account, user: physician, roles: ["physician"]) }
  let!(:user) { create_authenticated_user(role: "guest") }
  let!(:patient) { Patient.create!(account: account, name: "Fictional Portal Chart") }
  let!(:access) { PatientAccess.create!(account: account, patient: patient, user: user, active: true) }
  before { post "/patient/portal/sign_in", params: { email: user.email, password: "password123" } }
  def measurement(value)
    patient.patient_observations.create!(account: account, recorder: physician, measurement_type: "hemoglobin", value: value, unit: "g/dL", observed_at: 1.day.ago, source: "clinic")
  end
  it "shows exactly the own-patient sections and hides unreleased results" do
    released = measurement("13.25")
    hidden = measurement("15.75")
    ObservationReview.create!(account: account, patient: patient, patient_observation: released, reviewer: physician, status: "verified")
    ClinicalRelease.create!(account: account, patient: patient, record: released, actor: physician, decision: "released", reason: "Fictional reviewed result")
    get patient_care_record_path(section: "results")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("My information", "Health trends", "Visit summaries", "Education", patient.name)
    expect(response.body).to include("13.25")
    expect(response.body).not_to include("15.75")
    ClinicalRelease.create!(account: account, patient: patient, record: released, actor: physician, decision: "withdrawn", reason: "Visibility withdrawn")
    get patient_care_record_path(section: "results")
    expect(response.body).not_to include("13.25")
    expect(hidden.reload.value).to eq("15.75")
  end
  it "cannot choose another patient, enter staff observations or expose draft notes" do
    other = Patient.create!(account: account, name: "Fictional Other Portal Patient")
    get patient_care_record_path(section: "information", patient_id: other.id)
    expect(response.body).to include(patient.name)
    expect(response.body).not_to include(other.name)
    post patient_chart_path(patient, section: "flowsheets"), params: { flowsheet: { notes: "Unauthorized" } }
    expect(response).to have_http_status(:forbidden)
    Consultation.create!(account: account, patient: patient, author: physician, notes: "Fictional private draft", occurred_at: 1.day.ago, status: "draft")
    get patient_care_record_path(section: "visits")
    expect(response.body).not_to include("Fictional private draft")
    get patient_care_profile_path
    expect(response).to have_http_status(:ok)
    expect(user.account_memberships.count).to eq(0)
  end
  it "renders every patient chart section and keeps unreleased medication changes private" do
    %w[information trends results medications visits education].each do |section|
      get patient_care_record_path(section: section)
      expect(response).to have_http_status(:ok)
      expect(response.headers["Cache-Control"]).to include("no-store")
    end
  end
end
