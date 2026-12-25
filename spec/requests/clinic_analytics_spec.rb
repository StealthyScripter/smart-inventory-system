require "rails_helper"
RSpec.describe "Practice reporting and patient appointments", type: :request do
  let!(:account) { Account.create!(name: "Fictional reporting clinic", account_type: "enterprise_merchant") }
  let!(:patient) { Patient.create!(account: account, name: "Fictional reporting patient") }
  let!(:admin) { create_authenticated_user(role: "guest") }
  let!(:doctor) { create_authenticated_user(role: "guest") }
  let!(:portal) { create_authenticated_user(role: "guest") }
  before do
    ClinicMembership.create!(account: account, user: admin, roles: ["administrator"])
    ClinicMembership.create!(account: account, user: doctor, roles: ["physician"])
    PatientAccess.create!(account: account, patient: patient, user: portal, active: true)
  end
  def login(user, portal: false)
    post portal ? "/patient/portal/sign_in" : "/patient/sign_in", params: { email: user.email, password: "password123" }
  end
  it "calculates real denominators, current snapshots, missing-data limitations and separate financial totals" do
    Appointment.create!(account: account, patient: patient, physician: doctor, starts_at: Time.current, practitioner: doctor.full_name, status: "completed")
    Appointment.create!(account: account, patient: patient, starts_at: Time.current, practitioner: "Fictional", status: "cancelled")
    invoice = PatientInvoice.create!(account: account, patient: patient, recorder: admin, financial_actor: admin, currency: "USD", invoice_date: Date.current, due_date: Date.current)
    invoice.patient_invoice_lines.create!(description: "Fictional report charge", quantity: 1, unit_price: 100)
    ClinicBilling.issue!(invoice, actor: admin, reason: "Fictional report verification")
    ClinicBilling.post!(invoice, actor: admin, attributes: { entry_type: "payment", amount: 40, entry_date: Date.current, submission_token: SecureRandom.uuid, reason: "Fictional manual payment" })
    report = ClinicAnalytics.new(account, from: Date.current, to: Date.current)
    expect(report.metrics["Completion rate (%)"]).to eq(50)
    expect(report.metrics["Average waiting minutes"]).to be_nil
    expect(report.metrics["Provider utilization (%)"]).to be_nil
    expect(report.finances["USD"]["Invoiced charges"]).to eq(100)
    expect(report.finances["USD"]["Net cash including reversals"]).to eq(40)
    expect(report.finances["USD"]["Outstanding balances as of end date"]).to eq(60)
    expect(report.finances["USD"]["Collection rate for invoice cohort (%)"]).to eq(40)
    login(admin)
    get patient_analytics_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Unavailable", "denominator 2", "Recognized revenue")
    get patient_analytics_path(format: :csv)
    expect(response.body).to include("Definition", "Invoiced charges", "Provider utilization")
    get patient_consultations_path
    expect(response).to have_http_status(:forbidden)
    login(doctor)
    get patient_analytics_path
    expect(response).to have_http_status(:forbidden)
  end

  it "binds appointment requests to the portal identity and allows reception to schedule the same record" do
    login(portal, portal: true)
    post patient_care_appointments_path, params: { starts_at: 2.days.from_now.iso8601, patient_id: -1, physician_id: doctor.id, status: "completed" }
    appointment = Appointment.sole
    expect([appointment.patient, appointment.requested_by, appointment.status, appointment.physician_id]).to eq([patient, portal, "requested", nil])
    get patient_care_appointments_path
    expect(response.body).to include("Requested", "Awaiting clinic assignment")
    login(admin)
    patch patient_appointment_path(appointment), params: { appointment: { status: "scheduled", physician_id: doctor.id, lock_version: appointment.lock_version } }
    expect(appointment.reload.status).to eq("scheduled")
    expect(appointment.patient).to eq(patient)
    login(portal, portal: true)
    get patient_care_appointments_path
    expect(response.body).to include("Scheduled", doctor.full_name)
  end
end
