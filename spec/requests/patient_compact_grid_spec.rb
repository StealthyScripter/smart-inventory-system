require "rails_helper"
RSpec.describe "Compact Patient observation grids", type: :request do
  let!(:doctor) { create_authenticated_user(role: "guest") }
  let!(:account) { Account.create!(name: "Fictional compact grid clinic", account_type: "enterprise_merchant") }
  let!(:patient) { Patient.create!(account: account, name: "Fictional compact grid patient") }
  before do
    ClinicMembership.create!(account: account, user: doctor, roles: ["physician"])
    post "/patient/sign_in", params: { email: doctor.email, password: "password123" }
  end
  it "opens a separate compact form with one shared metadata dialog and no editable history table" do
    get patient_chart_path(patient, section: "flowsheets", record: 1)
    page = Nokogiri::HTML(response.body)
    grid = page.at_css("table.patient-flow")
    expect(grid).to be_nil
    expect(page.css("select[name$='[unit]']")).to be_empty
    expect(page.css("dialog[data-flowsheet-editor-target='dialog']").size).to eq(1)
    expect(page.css(".observation-entry input[type=number][name$='[value]']").size).to be > 5
    expect(page.at_css("textarea[name='flowsheet[notes]']")).to be_present
    expect(page.css("input[name='flowsheet[entries][weight][unit]'][type=hidden]").first["value"]).to eq("kg")
  end
  it "paginates distinct timestamps rather than joined observation rows" do
    14.times do |day|
      %w[weight heart_rate temperature].each do |type|
        PatientObservation.create!(account: account, patient: patient, recorder: doctor,
          measurement_type: type, value: { "weight" => "74", "heart_rate" => "72", "temperature" => "36.8" }.fetch(type),
          unit: PatientMeasurements.unit(type), source: "clinic", observed_at: Time.utc(2026, 12, 26, 9, 15) - day.days)
      end
    end
    get patient_chart_path(patient, section: "flowsheets")
    page = Nokogiri::HTML(response.body)
    expect(page.css(".patient-flow thead time").size).to eq(12)
    expect(page.at_css("a[href*='page=2']")).to be_present
    get patient_chart_path(patient, section: "flowsheets", page: 2)
    expect(Nokogiri::HTML(response.body).css(".patient-flow thead time").size).to eq(2)
  end
  it "preserves released patient-only pagination and the configured timestamp zone" do
    user = create_authenticated_user(role: "guest")
    PatientAccess.create!(account: account, patient: patient, user: user, active: true)
    14.times do |day|
      %w[hemoglobin sodium].each do |type|
        observation = PatientObservation.create!(account: account, patient: patient, recorder: doctor,
          measurement_type: type, value: type == "hemoglobin" ? "14" : "140",
          unit: PatientMeasurements.unit(type), source: "clinic", observed_at: Time.utc(2026, 12, 26, 9, 15) - day.days)
        ObservationReview.create!(account: account, patient: patient, patient_observation: observation, reviewer: doctor, status: "verified")
        ClinicalRelease.create!(account: account, patient: patient, record: observation, actor: doctor, decision: "released", reason: "Fictional reviewed result")
      end
    end
    post "/patient/portal/sign_in", params: { email: user.email, password: "password123" }
    Time.use_zone("Africa/Nairobi") do
      get patient_care_record_path(section: "results")
      page = Nokogiri::HTML(response.body)
      expect(page.css(".patient-flow thead time").size).to eq(12)
      expect(page.css(".patient-flow thead time").first.text).to include("12:15", "Africa/Nairobi")
      expect(page.text).to include("Blood count", "Kidney function and electrolytes")
      get patient_care_record_path(section: "results", page: 2)
      expect(Nokogiri::HTML(response.body).css(".patient-flow thead time").size).to eq(2)
    end
    expect(patient.patient_observations.maximum(:observed_at)).to eq(Time.utc(2026, 12, 26, 9, 15))
  end
  it "round-trips a clinic-local recording through UTC without changing clinical history" do
    Time.use_zone("Africa/Nairobi") do
      post patient_chart_path(patient, section: "flowsheets"), params: { flowsheet: {
        token: SecureRandom.uuid, observed_at: "2026-01-15T00:15",
        entries: { weight: { value: "74", unit: "kg" } }
      } }
      expect(response).to have_http_status(:see_other)
      observation = patient.patient_observations.sole.reload
      expect(observation.observed_at.utc).to eq(Time.utc(2026, 1, 14, 21, 15))
      get patient_chart_path(patient, section: "flowsheets")
      expect(Nokogiri::HTML(response.body).css(".patient-flow thead time").text).to include("15 Jan 2026", "00:15 EAT")
      get patient_chart_path(patient, section: "flowsheets", from: "2026-01-15", to: "2026-01-15")
      expect(Nokogiri::HTML(response.body).css(".patient-flow thead time").size).to eq(1)
    end
    expect(patient.patient_observations.sole.reload.observed_at.utc).to eq(Time.utc(2026, 1, 14, 21, 15))
  end
  it "shows read-only values and preserves source intervals, original units, abnormal flags and in-chart trends" do
    interval = PatientReferenceRange.build(low: "12", high: "16", unit: "g/dL", source: "Fictional sample laboratory", confirmed: "1")
    2.times do |i|
      PatientObservation.create!(account: account, patient: patient, recorder: doctor, measurement_type: "hemoglobin", value: i.zero? ? "10" : "18", unit: "g/dL", source: "clinic", observed_at: (i + 1).hours.ago, reference_interval: interval)
    end
    get patient_chart_path(patient, section: "results")
    page = Nokogiri::HTML(response.body)
    expect(page.css(".patient-flow input:not([type=hidden]), .patient-flow select, .patient-flow textarea")).to be_empty
    expect(page.css(".observation-abnormal").size).to eq(2)
    expect(page.css(".patient-flow a").any? { |a| a["href"].include?("measurement_type=hemoglobin") && a["href"].include?("#measurement-trend") }).to be true
    expect(page.text).to include("12.0–16.0", "Blood count")
    get patient_chart_path(patient, section: "results", measurement_type: "hemoglobin")
    expect(response.body).to include("Hemoglobin longitudinal trend", "Fictional sample laboratory")
    expect(patient.patient_observations.pluck(:value).sort).to eq(%w[10 18])
  end
end
