require "rails_helper"

RSpec.describe "Appointment date consistency", type: :request do
  include ActiveSupport::Testing::TimeHelpers
  let!(:account) { Account.create!(name: "Fictional date-check clinic", account_type: "enterprise_merchant") }
  let!(:patient) { Patient.create!(account: account, name: "Fictional date-check patient") }
  let!(:doctor) { create_authenticated_user(role: "guest") }
  let!(:reception) { create_authenticated_user(role: "guest") }

  before do
    ClinicMembership.create!(account: account, user: doctor, roles: ["physician"])
    ClinicMembership.create!(account: account, user: reception, roles: ["receptionist"])
    travel_to Time.utc(2026, 12, 25, 10)
  end
  after { travel_back }

  def appointment(at:, status: "scheduled")
    Appointment.create!(account: account, patient: patient, physician: doctor, practitioner: doctor.full_name, starts_at: at, status: status)
  end
  def sign_in(user)
    post "/patient/sign_in", params: { email: user.email, password: "password123" }
  end

  it "rejects future-date check-in and leaves timestamps, locking and audit unchanged" do
    entry = appointment(at: 1.day.from_now)
    sign_in(reception)
    audits = AuditLog.where(auditable: entry).count
    patch patient_appointment_path(entry), params: { appointment: { status: "checked_in", lock_version: entry.lock_version } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(entry.reload.status).to eq("scheduled")
    expect(entry.checked_in_at).to be_nil
    expect(entry.lock_version).to eq(0)
    expect(AuditLog.where(auditable: entry).count).to eq(audits)
  end

  it "rejects bypassing the queue to complete a future appointment" do
    entry = appointment(at: 1.day.from_now)
    sign_in(doctor)
    patch patient_appointment_path(entry), params: { appointment: { status: "completed", lock_version: entry.lock_version } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(entry.reload.status).to eq("scheduled")
    expect(entry.update(status: "in_triage")).to be(false)
    expect(Appointment.new(account: account, patient: patient, practitioner: "Fictional", starts_at: 1.day.from_now, status: "ready")).not_to be_valid
  end

  it "rejects linked intake and consultation before the appointment date without saving history" do
    entry = appointment(at: 1.day.from_now)
    sign_in(reception)
    expect do
      post patient_intakes_path(appointment_id: entry.id), params: { patient_intake: { chief_complaint: "Fictional future intake" } }
    end.not_to change(PatientIntake, :count)
    sign_in(doctor)
    expect do
      post patient_consultations_path, params: { consultation: { patient_id: patient.id, appointment_id: entry.id, occurred_at: Time.current, notes: "Fictional future encounter", status: "completed" } }
    end.not_to change(Consultation, :count)
    expect(response).to have_http_status(:unprocessable_content)
    expect(entry.reload.status).to eq("scheduled")
  end

  it "keeps future scheduling, rescheduling and cancellation available" do
    entry = appointment(at: 1.day.from_now)
    sign_in(reception)
    patch patient_appointment_path(entry), params: { appointment: { starts_at: 2.days.from_now, lock_version: entry.lock_version } }
    expect(response).to have_http_status(:see_other)
    patch patient_appointment_path(entry), params: { appointment: { status: "cancelled", lock_version: entry.reload.lock_version } }
    expect(response).to have_http_status(:see_other)
    expect(entry.reload.status).to eq("cancelled")
  end

  it "allows same-day early arrival but not a no-show before the scheduled time" do
    entry = appointment(at: 2.hours.from_now)
    sign_in(reception)
    patch patient_appointment_path(entry), params: { appointment: { status: "no_show", lock_version: entry.lock_version } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(entry.reload.status).to eq("scheduled")
    patch patient_appointment_path(entry), params: { appointment: { status: "checked_in", lock_version: entry.lock_version } }
    expect(response).to have_http_status(:see_other)
    expect(entry.reload.checked_in_at).to eq(Time.current)
    expect(entry.update(starts_at: 1.day.from_now)).to be(false)
    expect(entry.reload.starts_at).to eq(2.hours.from_now)
  end

  it "allows retrospective documentation but rejects an encounter dated before its appointment day" do
    entry = appointment(at: 1.day.ago)
    sign_in(doctor)
    post patient_consultations_path, params: { consultation: { patient_id: patient.id, appointment_id: entry.id, occurred_at: 2.days.ago, notes: "Fictional inconsistent date" } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(Consultation.count).to eq(0)
    post patient_consultations_path, params: { consultation: { patient_id: patient.id, appointment_id: entry.id, occurred_at: 1.day.ago, notes: "Fictional retrospective visit" } }
    expect(response).to have_http_status(:see_other)
    expect(entry.reload.status).to eq("completed")
  end
end
