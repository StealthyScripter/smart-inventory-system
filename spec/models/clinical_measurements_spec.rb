require "rails_helper"
RSpec.describe "Clinical measurement integrity", type: :model do
  let!(:account) { Account.create!(name: "Fictional measurement clinic", account_type: "enterprise_merchant") }
  let!(:staff) { User.create!(first_name: "Fictional", last_name: "Physician", email: "catalog@example.org", password: "Password123!", role: "guest") }
  let!(:grant) { ClinicMembership.create!(account: account, user: staff, roles: ["physician"]) }
  let!(:patient) { Patient.create!(account: account, name: "Fictional History Patient") }
  def record(**data)
    patient.patient_observations.create!({ account: account, recorder: staff, measurement_type: "weight", value: "70", unit: "kg", observed_at: 1.day.ago, source: "clinic" }.merge(data))
  end

  it "includes all requested groups and validates each supported format" do
    expect(PatientMeasurements.types).to include(*%w[waist_circumference body_fat_percentage fat_mass lean_body_mass skeletal_muscle_mass total_body_water total_body_water_percentage visceral_fat bone_mineral_content postprandial_glucose fasting_insulin apolipoprotein_a1 apolipoprotein_b lipoprotein_a hs_crp blood_urea_nitrogen egfr_reported urine_albumin urine_creatinine urine_albumin_creatinine_ratio alt ast alp ggt direct_bilirubin albumin total_protein globulin red_cell_count mean_corpuscular_volume mean_corpuscular_hemoglobin mean_corpuscular_hemoglobin_concentration red_cell_distribution_width basophil_percentage tsh free_t3 free_t4 vitamin_d vitamin_b12 folate ferritin serum_iron total_iron_binding_capacity transferrin_saturation cortisol testosterone estradiol crp esr uric_acid daily_steps fatigue_level])
    PatientMeasurements::NUMERIC.each do |type, (unit, minimum, maximum)|
      expect(PatientMeasurements.normalize(type, ((minimum + maximum) / 2).floor.to_s, unit)[1]).to eq(unit)
    end
    expect { PatientMeasurements.normalize("smoking_status", "invented", "category") }.to raise_error(ArgumentError)
    expect { PatientMeasurements.normalize("pain_score", "1.5", "0–10") }.to raise_error(ArgumentError)
    expect { PatientMeasurements.normalize("fasting_status", "yes", "boolean") }.to raise_error(ArgumentError)
    expect(PatientMeasurements.normalize("fasting_status", "false", "boolean").first).to eq("false")
    expect { PatientMeasurements.normalize("medication_adherence_report", '{"scheduled_doses":2,"taken_doses":3,"period_start":"2026-01-01","period_end":"2026-01-02"}', "JSON") }.to raise_error(ArgumentError)
    expect { PatientMeasurements.normalize("activity_log", '{"activity":"walking","minutes":30,"days":3}', "JSON") }.not_to raise_error
  end

  it "preserves originals and uses analyte-specific documented conversion factors" do
    row = record(value: "154", unit: "lb")
    expect([row.value, row.original_value, row.unit, row.original_unit]).to eq(["154", "154", "lb", "lb"])
    expect(row.numeric_value).to eq(BigDecimal("69.85322498"))
    expect(PatientMeasurements.normalize("height", "70", "in").first).to eq("177.8")
    expect(BigDecimal(PatientMeasurements.normalize("temperature", "98.6", "°F").first)).to eq(37)
    { "fasting_glucose" => "0.0555", "total_cholesterol" => "0.0259", "triglycerides" => "0.0113" }.each do |type, factor|
      expect(BigDecimal(PatientMeasurements.normalize(type, (BigDecimal(factor)*100).to_s("F"), "mmol/L").first)).to eq(100)
    end
    expect(BigDecimal(PatientMeasurements.normalize("hba1c", "53.01", "mmol/mol").first)).to eq(7)
    expect(BigDecimal(PatientMeasurements.normalize("fasting_insulin", "60", "pmol/L").first)).to eq(10)
    expect { record(unit: "mmol/L") }.to raise_error(ActiveRecord::RecordInvalid)
    expect { record(value: "1e999") }.to raise_error(ActiveRecord::RecordInvalid)
  end

  it "blocks direct SQL modifications and deletion of original observations" do
    row = record
    %w[UPDATE DELETE].each do |operation|
      expect do
        PatientObservation.transaction(requires_new: true) do
          sql = operation == "UPDATE" ? "UPDATE patient_observations SET value = '1' WHERE id = #{row.id}" : "DELETE FROM patient_observations WHERE id = #{row.id}"
          PatientObservation.connection.execute(sql)
        end
      end.to raise_error(ActiveRecord::StatementInvalid, /append-only/)
    end
    expect(row.reload.value).to eq("70")
  end

  it "uses only reviewed patient reports and excludes superseded and rejected values" do
    portal = User.create!(first_name: "Fictional", last_name: "Reporter", email: "reporter@example.org", password: "Password123!", role: "guest")
    PatientAccess.create!(account: account, patient: patient, user: portal, active: true)
    original = record
    reported = record(value: "80", recorder: portal, patient_reported: true, source: "patient-reported")
    expect(PatientSummary.new(patient).values("weight")).to eq([70])
    ObservationReview.create!(account: account, patient: patient, patient_observation: reported, reviewer: staff, status: "verified")
    expect(PatientSummary.new(patient).values("weight")).to contain_exactly(70, 80)
    correction = record(previous: original, correction_reason: "Typographic correction", value: "65")
    expect(PatientSummary.new(patient).values("weight")).to contain_exactly(65, 80)
    ObservationReview.create!(account: account, patient: patient, patient_observation: correction, reviewer: staff, status: "rejected")
    expect(PatientSummary.new(patient).values("weight")).to eq([80])
    expect { record(previous: correction, correction_reason: "Invalid ownership", recorder: portal, patient_reported: true) }.to raise_error(ActiveRecord::RecordInvalid)
  end

  it "retains the full history and labels downsampling while keeping endpoints and extrema" do
    405.times { |i| record(value: (50+i%100).to_s, observed_at: (500-i).hours.ago) }
    item = PatientTrend.series(patient.patient_observations.current).sole
    expect(item[:count]).to eq(405)
    expect(item[:sampled]).to be(true)
    expect(item[:rows].size).to be <= 400
    expect(item[:rows].map(&:numeric_value).minmax).to eq([50, 149])
    expect(item[:rows].first.observed_at).to eq(patient.patient_observations.order(:observed_at).first.observed_at)
    stats = PatientSummary.new(patient).statistics("weight")
    expect(stats[:count]).to eq(405)
    expect(stats[:standard_deviation]).to be > 0
  end

  it "warns about normalized demographic matches and requires an auditable distinct-record acknowledgment" do
    patient.update!(name: "Fictional O'Name", date_of_birth: "2000-01-01", phone: "+1 (555) 012-3456")
    duplicate = Patient.new(account: account, name: "FICTIONAL O Name", date_of_birth: "2000-01-01", phone: "15550123456")
    expect(duplicate).not_to be_valid
    expect(duplicate.potential_duplicates).to include(patient)
    duplicate.duplicate_acknowledged = "1"
    duplicate.duplicate_reason = "Confirmed two distinct fictional identities"
    expect(duplicate).to be_valid
    expect(patient.reload.name).to eq("Fictional O'Name")
  end
end
