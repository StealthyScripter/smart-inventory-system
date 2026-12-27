require "rails_helper"
RSpec.describe "Simplified clinical workspace", type: :request do
  let!(:doctor) { create_authenticated_user(role: "guest") }
  let!(:account) { Account.create!(name: "Fictional workspace clinic", account_type: "enterprise_merchant") }
  let!(:membership) { ClinicMembership.create!(account: account, user: doctor, roles: ["physician"]) }
  let!(:patient) { Patient.create!(account: account, name: "Fictional Chart Patient", date_of_birth: Date.new(1990, 1, 1)) }
  def sign_in(user)
    post "/patient/sign_in", params: { email: user.email, password: "password123" }
  end
  def record(entries = {}, **extras)
    post patient_chart_path(patient, section: "flowsheets"), params: { flowsheet: { token: SecureRandom.uuid, observed_at: 1.minute.ago.iso8601, entries: entries }.merge(extras) }
  end
  before { sign_in(doctor) }
  it "shows the requested provider navigation and consistent chart header" do
    get patient_patient_path(patient)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Patient information", "Flowsheets", "Results", "MAR", "Prevention", patient.identifier)
    get patient_chart_path(patient, section: "flowsheets", record: "1")
    expect(response.body).to include("Observation time", "Save observations", "flowsheet[entries][weight][value]")
    expect(response.body).not_to include('required="required" name="flowsheet[entries][weight][value]"')
    get patient_profile_path
    expect(response).to have_http_status(:ok)
    get new_patient_consultation_path(patient_id: patient.id)
    expect(Nokogiri::HTML(response.body).at_css("select[name='consultation[patient_id]'][disabled]")).to be_present
    expect(Nokogiri::HTML(response.body).at_css("input[type=hidden][name='consultation[patient_id]']")["value"]).to eq(patient.id.to_s)
  end
  it "records only filled cells and retains batch notes, actor and original units" do
    record({ "weight" => { value: "75", unit: "kg" }, "heart_rate" => { value: "", unit: "beats/min" } }, notes: "Fictional observation note")
    expect(response).to have_http_status(:see_other)
    observation = patient.patient_observations.sole
    expect(observation.measurement_type).to eq("weight")
    expect(observation.notes).to eq("Fictional observation note")
    expect(observation.recorder).to eq(doctor)
    expect(observation.original_unit).to eq("kg")
    expect(observation.collection_context).to eq("clinical_grid:flowsheets")
    get patient_chart_path(patient, section: "flowsheets")
    expect(response.body).to include("75", "Fictional observation note")
  end
  it "allows multiple measurements and notes alone, rejects empty saves, and rolls back invalid batches" do
    record({ "systolic_bp" => { value: "120" }, "diastolic_bp" => { value: "80" } })
    expect(patient.patient_observations.count).to eq(2)
    record({}, notes: "Fictional standalone note")
    expect(patient.patient_observations.where(measurement_type: "flowsheet_note").sole.value).to eq("Fictional standalone note")
    record
    expect(response).to have_http_status(:unprocessable_content)
    expect(patient.patient_observations.count).to eq(3)
    record({ "weight" => { value: "76" }, "heart_rate" => { value: "invalid" } })
    expect(response).to have_http_status(:unprocessable_content)
    expect(patient.patient_observations.count).to eq(3)
  end
  it "deduplicates exact submissions and refuses changed retries" do
    data = { token: SecureRandom.uuid, observed_at: 1.minute.ago.iso8601, entries: { weight: { value: "75", unit: "kg" } } }
    2.times { post patient_chart_path(patient, section: "flowsheets"), params: { flowsheet: data } }
    expect(patient.patient_observations.count).to eq(1)
    data[:entries][:weight][:value] = "76"
    post patient_chart_path(patient, section: "flowsheets"), params: { flowsheet: data }
    expect(response).to have_http_status(:unprocessable_content)
    expect(patient.patient_observations.sole.value).to eq("75")
  end
  it "limits administrators to basic vital signs without clinical notes, results or prescriptions" do
    admin = create_authenticated_user(role: "guest")
    ClinicMembership.create!(account: account, user: admin, roles: ["administrator"])
    sign_in(admin)
    record({ "weight" => { value: "74" } })
    expect(response).to have_http_status(:see_other)
    expect(patient.patient_observations.sole.recorder).to eq(admin)
    interval = PatientReferenceRange.build(low: "60", high: "80", unit: "kg", source: "Fictional", confirmed: "1")
    post patient_observations_path(patient_id: patient.id), params: { patient_observation: { measurement_type: "weight", value: "74", unit: "kg", source: "clinic", observed_at: 1.minute.ago.iso8601, reference_interval: interval } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(patient.patient_observations.count).to eq(1)
    record({ "hba1c" => { value: "6" } })
    expect(response).to have_http_status(:forbidden)
    record({}, notes: "Not an authorized clinical note")
    expect(response).to have_http_status(:unprocessable_content)
    %w[results notes mar prevention].each do |section|
      get patient_chart_path(patient, section: section)
      expect(response).to have_http_status(:forbidden)
    end
    get patient_chart_path(patient, section: "information")
    expect(response.body).not_to include('>MAR</a>', '>Notes</a>', '>Results</a>')
    get patient_profile_path
    expect(response).to have_http_status(:ok)
  end
  it "denies reception observation entry and cross-organization charts" do
    receptionist = create_authenticated_user(role: "guest")
    ClinicMembership.create!(account: account, user: receptionist, roles: ["receptionist"])
    sign_in(receptionist)
    record({ "weight" => { value: "74" } })
    expect(response).to have_http_status(:forbidden)
    foreign = Patient.create!(account: Account.create!(name: "Foreign chart", account_type: "enterprise_merchant"), name: "Foreign patient")
    get patient_chart_path(foreign, section: "information")
    expect(response).to have_http_status(:not_found)
    expect(patient.patient_observations.count).to eq(0)
  end
  it "records longitudinal labs with contextual ranges while old ranges stay neutral" do
    2.times do |i|
      post patient_chart_path(patient, section: "results"), params: { flowsheet: { token: SecureRandom.uuid, observed_at: (i + 1).days.ago.iso8601,
        entries: { hemoglobin: { value: i == 0 ? "10" : "14", unit: "g/dL", low: "12", high: "16", range_source: "Fictional patient-specific laboratory", range_confirmed: "1" } } } }
      expect(response).to have_http_status(:see_other)
    end
    get patient_chart_path(patient, section: "results", measurement_type: "hemoglobin")
    expect(response.body).to include("Below reference range", "Fictional patient-specific laboratory", "longitudinal trend")
    expect(PatientReferenceRange.for(patient.patient_observations.order(:id).first)[:flag]).to eq(:low)
    record({ "heart_rate" => { value: "90", low: "60", high: "80", range_source: "Unconfirmed source" } })
    expect(response).to have_http_status(:unprocessable_content)
    expect(patient.patient_observations.count).to eq(2)
  end
  it "keeps qualitative trends chronological and preserves correction access" do
    record({ "symptoms" => { value: "Fictional symptom report" } })
    observation = patient.patient_observations.sole
    get patient_chart_path(patient, section: "flowsheets", measurement_type: "symptoms")
    expect(response.body).to include("Fictional symptom report", "Applicable source range")
    expect(response.body).not_to include('<polyline')
    get new_patient_observation_path(patient_id: patient.id, previous_id: observation.id)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Fictional symptom report")
    expect { observation.update!(value: "Overwritten") }.to raise_error(ActiveRecord::ReadOnlyRecord)
  end
  it "uses configured application time consistently and refuses future observations" do
    Time.use_zone("America/New_York") do
      post patient_chart_path(patient, section: "flowsheets"), params: { flowsheet: { token: SecureRandom.uuid,
        observed_at: "2026-12-01T08:15", entries: { systolic_bp: { value: "120" }, diastolic_bp: { value: "80" } } } }
      expect(response).to have_http_status(:see_other)
      expect(patient.patient_observations.pluck(:observed_at).uniq).to eq([Time.utc(2026, 12, 1, 13, 15)])
      get patient_chart_path(patient, section: "flowsheets", record: "1")
      expect(response.body).to include("America/New_York", "08:15")
    end
    record({ "weight" => { value: "76" } }, observed_at: 1.day.from_now.iso8601)
    expect(response).to have_http_status(:unprocessable_content)
    expect(patient.patient_observations.count).to eq(2)
  end

  it "paginates date columns without truncating filtered trends or historical records" do
    15.times do |i|
      patient.patient_observations.create!(account: account, recorder: doctor, measurement_type: "weight", value: (70 + i).to_s,
        unit: "kg", observed_at: (30 - i).days.ago.change(hour: 10, min: 0, sec: 0), source: "clinic")
    end
    get patient_chart_path(patient, section: "flowsheets", measurement_type: "weight")
    document = Nokogiri::HTML(response.body)
    expect(document.css(".patient-flow thead th").size).to eq(13)
    expect(document.css("#measurement-trend tbody tr").size).to eq(15)
    get patient_chart_path(patient, section: "flowsheets", page: 2)
    expect(Nokogiri::HTML(response.body).css(".patient-flow thead th").size).to eq(4)
    expect(patient.patient_observations.count).to eq(15)
    get patient_chart_path(patient, section: "flowsheets", from: "not-a-date")
    expect(response).to have_http_status(:bad_request)
  end
end
