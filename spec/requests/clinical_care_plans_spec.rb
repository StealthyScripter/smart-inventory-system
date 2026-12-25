require "rails_helper"
RSpec.describe "Versioned clinical care", type: :request do
  let!(:account) { Account.create!(name: "Fictional treatment clinic", account_type: "enterprise_merchant") }
  let!(:patient) { Patient.create!(account: account, name: "Fictional Treatment Patient") }
  let!(:doctor) { create_authenticated_user(role: "guest") }
  let!(:portal) { create_authenticated_user(role: "guest") }
  before do
    ClinicMembership.create!(account: account, user: doctor, roles: ["physician"])
    PatientAccess.create!(account: account, patient: patient, user: portal, active: true)
    sign_in(doctor)
  end
  def sign_in(user, portal: false)
    post portal ? "/patient/portal/sign_in" : "/patient/sign_in", params: { email: user.email, password: "password123" }
  end
  def plan
    @plan ||= TreatmentPlan.create!(account: account, patient: patient, physician: doctor, author: doctor, title: "Fictional documented care", start_date: Date.current - 10,
      status: "active", clinical_notes: "Internal treatment note", patient_instructions: "Fictional released instructions", change_actor: doctor)
  end
  def release(record)
    ClinicalRelease.create!(account: account, patient: patient, record: record, actor: doctor, decision: "released", reason: "Clinician reviewed")
  end

  it "persists plans, goals and tasks with auditable version changes and traceable arithmetic" do
    get new_patient_treatment_plan_path(patient_id: patient.id)
    expect(response).to have_http_status(:ok)
    post patient_treatment_goals_path(treatment_plan_id: plan.id), params: { treatment_goal: { description: "Documented fictional target", measurement_type: "weight", baseline_value: "100", target_value: "80", unit: "kg", direction: "decrease", start_date: Date.current - 5 } }
    goal = TreatmentGoal.sole
    PatientObservation.create!(account: account, patient: patient, recorder: doctor, measurement_type: "weight", value: "90", unit: "kg", observed_at: 1.day.ago, source: "clinic")
    expect(goal.progress[:percentage]).to eq(50)
    expect(goal.progress[:observation]).to be_a(PatientObservation)
    release(plan.reload)
    post patient_treatment_activities_path(treatment_plan_id: plan.id), params: { treatment_activity: { activity_type: "education", description: "Fictional education task", patient_instructions: "Released task instructions" } }
    expect(TreatmentActivity.sole.status).to eq("pending")
    expect(plan.reload).not_to be_released_to_patient
    patch patient_treatment_plan_path(plan), params: { treatment_plan: { title: "Updated fictional plan", lock_version: plan.lock_version, change_reason: "Documented clinical review" } }
    expect(plan.reload.title).to eq("Updated fictional plan")
    expect(plan.clinical_revisions.count).to eq(4)
    expect(JSON.parse(plan.clinical_revisions.order(:version).first.snapshot)["title"]).to eq("Fictional documented care")
    get patient_treatment_plan_path(plan)
    expect(response.body).to include("Version history", "50.0", "Fictional education task")
    goal.update!(target_value: 100, change_actor: doctor, change_reason: "Baseline equals target")
    expect(goal.progress[:percentage]).to be_nil
  end

  it "records medication reconciliation and separates documented supply from actual consumption" do
    post patient_medication_records_path, params: { medication_record: { patient_id: patient.id, name: "Fictional Medication", prescriber_id: doctor.id, start_date: Date.current - 5, refill_date: Date.current + 20, quantity_supplied: "30", days_supplied: "30", status: "active", patient_instructions: "Fictional clinician instructions", notes: "Internal medication note" } }
    medication = MedicationRecord.sole
    expect(medication.supply_summary[:documented_days_remaining]).to eq(25)
    expect(medication.supply_summary[:documented_quantity_remaining]).to eq(25)
    patch patient_medication_record_path(medication), params: { medication_record: { status: "discontinued", lock_version: medication.lock_version, change_reason: "Clinician documented discontinuation" } }
    expect(medication.reload.status).to eq("discontinued")
    expect(medication.clinical_revisions.count).to eq(2)
    get patient_medication_record_path(medication)
    expect(response.body).to include("not evidence of actual consumption", "Internal medication note")
    get patient_medication_records_path
    expect(response).to have_http_status(:ok)
  end

  it "shows only explicitly released plan versions and safe medication fields to the linked patient" do
    release(plan)
    medication = MedicationRecord.create!(account: account, patient: patient, prescriber: doctor, recorder: doctor, name: "Fictional released medicine", start_date: Date.current,
      notes: "Private medication notes", patient_instructions: "Released medication instruction", change_actor: doctor)
    release(medication)
    sign_in(portal, portal: true)
    get patient_care_treatments_path
    expect(response.body).to include("Fictional released instructions", "Released medication instruction")
    expect(response.body).not_to include("Internal treatment note", "Private medication notes")
    post patient_care_treatments_path(treatment_plan_id: plan.id), params: { body: "Fictional patient progress feedback" }
    expect(TreatmentFeedback.sole.author).to eq(portal)
    get patient_treatment_plan_path(plan)
    expect(response).to have_http_status(:forbidden)
    plan.update!(patient_instructions: "Unreleased changed instructions", change_actor: doctor, change_reason: "Clinician changed instructions")
    get patient_care_treatments_path
    expect(response.body).not_to include("Unreleased changed instructions")
  end

  it "rejects cross-patient goal/medication links and receptionist access" do
    other = Patient.create!(account: account, name: "Fictional distinct patient")
    invalid = MedicationRecord.new(account: account, patient: other, treatment_plan: plan, prescriber: doctor, recorder: doctor, name: "Fictional unrelated medication", start_date: Date.current, change_actor: doctor)
    expect(invalid).not_to be_valid
    receptionist = create_authenticated_user(role: "guest")
    ClinicMembership.create!(account: account, user: receptionist, roles: ["receptionist"])
    sign_in(receptionist)
    get patient_treatment_plans_path
    expect(response).to have_http_status(:forbidden)
    get patient_medication_records_path
    expect(response).to have_http_status(:forbidden)
  end
end
