require "rails_helper"

RSpec.describe "Practice measurement settings", type: :request do
  let!(:doctor) { create_authenticated_user(role: "guest") }
  let!(:account) { Account.create!(name: "Fictional settings clinic", account_type: "enterprise_merchant") }
  let!(:patient) { Patient.create!(account: account, name: "Fictional settings patient") }
  before do
    ClinicMembership.create!(account: account, user: doctor, roles: ["physician"])
    post "/patient/sign_in", params: { email: doctor.email, password: "password123" }
  end

  def configure(attributes = {})
    patch patient_measurement_setting_path(measurement_type: "weight"), params: { clinical_measurement_setting: {
      display_name: "Weight", category: "Vital Signs", preferred_unit: "kg", available: "1"
    }.merge(attributes) }
  end

  def record(value:, unit: "kg", **extra)
    post patient_chart_path(patient, section: "flowsheets"), params: { flowsheet: {
      token: SecureRandom.uuid, observed_at: 1.minute.ago.iso8601,
      entries: { weight: { value: value, unit: unit }.merge(extra) }
    } }
  end

  it "persists supported units and scopes configuration to the practice" do
    configure(preferred_unit: "lb")
    expect(response).to have_http_status(:see_other)
    setting = ClinicalMeasurementSetting.find_by!(account: account, measurement_type: "weight")
    expect(setting.preferred_unit).to eq("lb")
    get patient_chart_path(patient, section: "flowsheets", record: 1)
    expect(Nokogiri::HTML(response.body).at_css("input[name='flowsheet[entries][weight][unit]']")["value"]).to eq("lb")
    configure(preferred_unit: "unsafe")
    expect(response).to have_http_status(:unprocessable_content)
    expect(setting.reload.preferred_unit).to eq("lb")
    foreign = Account.create!(name: "Other fictional clinic", account_type: "enterprise_merchant")
    expect(ClinicalMeasurementSetting.where(account: foreign)).to be_empty
    patch patient_measurement_setting_path(measurement_type: "invented"), params: { clinical_measurement_setting: { preferred_unit: "kg" } }
    expect(response).to have_http_status(:not_found)
  end

  it "requires documented ordered numeric intervals and preserves historical context prospectively" do
    configure(lower_limit: "not numeric", upper_limit: "90", reference_source: "Fictional source", reference_context: "Specific adult sample", reference_confirmed: "1")
    expect(response).to have_http_status(:unprocessable_content)
    configure(lower_limit: "50", upper_limit: "90", reference_source: "Fictional source", reference_context: "Specific adult sample", reference_confirmed: "1")
    expect(response).to have_http_status(:see_other)
    setting = ClinicalMeasurementSetting.find_by!(account: account, measurement_type: "weight")
    record(value: "95")
    expect(patient.patient_observations.last.reference_interval).to be_blank
    record(value: "95", use_practice_range: "1", catalog_version: setting.lock_version)
    observation = patient.patient_observations.last
    expect(JSON.parse(observation.reference_interval)).to include("context" => "Specific adult sample", "catalog_version" => setting.lock_version)
    original = observation.attributes
    configure(preferred_unit: "lb", lower_limit: "110", upper_limit: "200", reference_source: "Revised fictional source", reference_context: "Another applicable sample", reference_confirmed: "1", lock_version: setting.lock_version)
    expect(response).to have_http_status(:see_other)
    expect(observation.reload.attributes).to eq(original)
    expect { record(value: "96", use_practice_range: "1", catalog_version: 0) }.not_to change(PatientObservation, :count)
  end

  it "disables routine recording while retaining historical access and protects stale edits" do
    record(value: "70")
    configure(available: "0")
    expect(response).to have_http_status(:see_other)
    expect { record(value: "71") }.not_to change(PatientObservation, :count)
    get patient_chart_path(patient, section: "flowsheets")
    expect(response.body).to include("70")
    setting = ClinicalMeasurementSetting.find_by!(account: account, measurement_type: "weight")
    configure(available: "1", lock_version: setting.lock_version)
    configure(display_name: "Stale name", lock_version: setting.lock_version)
    expect(response).to have_http_status(:conflict)
    expect(setting.reload.display_name).to eq("Weight")
  end

  it "denies administrator configuration without granting clinical authority" do
    membership = ClinicMembership.find_by!(account: account, user: doctor)
    membership.update!(roles: ["administrator"])
    configure
    expect(response).to have_http_status(:forbidden)
    expect(ClinicalMeasurementSetting.count).to eq(0)
  end
end
