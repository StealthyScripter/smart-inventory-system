require "rails_helper"

RSpec.describe "Patient tracking", type: :model do
  let(:staff) { User.create!(first_name: "Fictional", last_name: "Staff", email: "tracking@example.org", password: "Password123!", role: "supplier") }
  let(:account) { Account.create_with_owner!(creator: staff, name: "Fictional Clinic", account_type: "enterprise_merchant") }
  let(:patient) { Patient.create!(account: account, name: "Fictional Patient", date_of_birth: "2000-06-15") }
  before { ClinicMembership.create!(account: account, user: staff, roles: ["physician"]) }
  def record(type, value, at: 1.day.ago, **attributes)
    patient.patient_observations.create!({ account: account, recorder: staff, measurement_type: type,
      value: value, unit: PatientMeasurements.unit(type), observed_at: at, source: "clinic" }.merge(attributes))
  end

  it "generates stable identifiers, calculates age and detects duplicates" do
    expect(patient.identifier).to start_with("PAT-")
    expect(patient.age(on: Date.new(2026, 6, 14))).to eq(25)
    expect(patient.age(on: Date.new(2026, 6, 15))).to eq(26)
    expect(Patient.new(account: account, name: " fictional patient ", date_of_birth: patient.date_of_birth)).not_to be_valid
    expect(Patient.new(account: account, name: "Unknown age").age).to be_nil
  end

  it "rejects a supplied invalid birth date instead of silently treating it as unknown" do
    record = Patient.new(account: account, name: "Fictional invalid birth date", date_of_birth: "not-a-date")
    expect(record).not_to be_valid
    expect(record.errors[:date_of_birth]).not_to be_empty
  end

  it "can correct an erroneous measurement type while retaining the original" do
    original = record("weight", "80")
    correction = record("height", "180", previous: original, correction_reason: "Wrong measurement selected")
    expect(patient.patient_observations.current).to contain_exactly(correction)
    expect(original.reload.measurement_type).to eq("weight")
    expect(PatientSummary.new(patient).calculations["BMI (kg/m²)"]).to be_nil
  end

  it "rejects malformed, missing, nonfinite and out-of-range observations" do
    %w[abc NaN Infinity -1 101].each do |value|
      expect { record("oxygen_saturation", value) }.to raise_error(ActiveRecord::RecordInvalid)
    end
    expect { record("weight", "50", unit: "stone") }.to raise_error(ActiveRecord::RecordInvalid)
    expect { record("weight", "50", at: 1.day.from_now) }.to raise_error(ActiveRecord::RecordInvalid)
    expect { record("symptoms", "") }.to raise_error(ActiveRecord::RecordInvalid)
  end

  it "preserves originals and allows one correction at each step" do
    original = record("weight", "80")
    correction = record("weight", "70", previous: original, correction_reason: "Entry error")
    expect { original.update!(value: "60") }.to raise_error(ActiveRecord::ReadOnlyRecord)
    expect { original.destroy! }.to raise_error(ActiveRecord::RecordNotDestroyed)
    expect { record("weight", "65", previous: original, correction_reason: "Another error") }.to raise_error(ActiveRecord::RecordInvalid)
    expect(patient.patient_observations.current).to contain_exactly(correction)
    expect(original.reload.value).to eq("80")
  end

  it "uses corrected history for calculations and requires paired blood pressures" do
    record("height", "200", at: 3.days.ago)
    record("weight", "100", at: 2.days.ago)
    original = record("weight", "95")
    record("weight", "90", previous: original, correction_reason: "Typo")
    at = 2.hours.ago.change(usec: 0)
    record("systolic_bp", "120", at: at)
    expect(PatientSummary.new(patient).calculations["Mean arterial pressure estimate (mmHg)"]).to be_nil
    record("diastolic_bp", "75", at: at)
    record("hba1c", "7", at: 2.days.ago)
    record("hba1c", "6.5")
    record("fasting_glucose", "100")
    record("random_glucose", "140")
    result = PatientSummary.new(patient).calculations
    expect(result["BMI (kg/m²)"]).to eq(22.5)
    expect(result["Weight change (kg)"]).to eq(-10)
    expect(result["Weight change (%)"]).to eq(-10)
    expect(result["Mean arterial pressure estimate (mmHg)"]).to eq(90)
    expect(result["Pulse pressure (mmHg)"]).to eq(45)
    expect(result["HbA1c change (percentage points)"]).to eq(-0.5)
    expect(result["Average recorded glucose (mg/dL)"]).to eq(120)
  end

  it "leaves unavailable calculations empty" do
    expect(PatientSummary.new(patient).calculations.except("Age (years)").values).to all(be_nil)
  end
end
