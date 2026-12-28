require "rails_helper"

RSpec.describe "Explicit healthcare workspaces", type: :request do
  let!(:account) { Account.create!(name: "Fictional explicit clinic", account_type: "enterprise_merchant") }
  let!(:patient) { Patient.create!(account: account, name: "Fictional Clinic Patient", date_of_birth: "2000-01-01") }
  def staff(role)
    user = create_authenticated_user(role: "guest")
    ClinicMembership.create!(account: account, user: user, roles: [role])
    user
  end
  def sign_in(user, portal: false)
    post portal ? "/patient/portal/sign_in" : "/patient/sign_in", params: { email: user.email, password: "password123" }
    expect(response).to have_http_status(:see_other)
  end

  it "keeps Inventory membership separate from clinical access and chooses explicit multiple roles" do
    inventory_owner = create_authenticated_user(role: "supplier")
    account.add_member!(inventory_owner, role: "owner")
    sign_in(inventory_owner)
    get patient_root_path
    expect(response).to have_http_status(:forbidden)
    grant = ClinicMembership.create!(account: account, user: inventory_owner, roles: %w[administrator physician])
    get patient_root_path
    expect(response).to redirect_to(patient_workspace_path)
    patch patient_workspace_path, params: { membership_id: grant.id, role: "administrator" }
    get patient_root_path
    expect(response).to redirect_to(patient_appointments_path)
    follow_redirect!
    expect(response.body).to include("Appointments", "Administrator workspace")
    get patient_consultations_path
    expect(response).to have_http_status(:forbidden)
    patch patient_workspace_path, params: { membership_id: grant.id, role: "physician" }
    get patient_root_path
    expect(response.body).to include("Clinical workspace", "Patients awaiting review")
  end

  it "connects reception check-in, triage intake/vitals and physician documentation to the same patient" do
    doctor = staff("physician")
    receptionist = staff("receptionist")
    triage = staff("triage")
    sign_in(receptionist)
    post patient_appointments_path, params: { appointment: { patient_id: patient.id, starts_at: Time.current, physician_id: doctor.id, practitioner: doctor.full_name } }
    appointment = Appointment.sole
    patch patient_appointment_path(appointment), params: { appointment: { status: "checked_in", lock_version: appointment.lock_version } }
    expect(appointment.reload.checked_in_at).to be_present
    get patient_reception_path
    expect(response.body).to include("Queue", patient.name)
    get patient_observations_path(patient_id: patient.id)
    expect(response).to have_http_status(:forbidden)
    sign_in(triage)
    post patient_intakes_path(appointment_id: appointment.id), params: { patient_intake: { chief_complaint: "Fictional complaint", symptoms: "Fictional symptoms", recorder_id: receptionist.id } }
    expect(PatientIntake.sole.recorder).to eq(triage)
    post patient_observations_path(patient_id: patient.id), params: { patient_observation: { measurement_type: "weight", value: "70", unit: "kg", observed_at: 1.minute.ago, source: "clinic" } }
    expect(response).to have_http_status(:see_other)
    expect(PatientObservation.sole.recorder).to eq(triage)
    expect do
      post patient_observations_path(patient_id: patient.id), params: { patient_observation: { measurement_type: "hba1c", value: "6", unit: "%", observed_at: 1.minute.ago, source: "laboratory" } }
    end.not_to change(PatientObservation, :count)
    expect(response).to have_http_status(:forbidden)
    patch patient_appointment_path(appointment), params: { appointment: { status: "ready", lock_version: appointment.lock_version } }
    expect(appointment.reload.status).to eq("ready")
    sign_in(doctor)
    post patient_consultations_path, params: { consultation: { patient_id: patient.id, appointment_id: appointment.id, occurred_at: 1.minute.ago, notes: "Fictional clinical documentation", status: "completed" } }
    expect(response).to have_http_status(:see_other)
    expect(Consultation.sole.patient).to eq(patient)
    expect(appointment.reload.status).to eq("completed")
    sign_in(receptionist)
    get patient_patient_path(patient)
    expect(response.body).not_to include("Fictional clinical documentation")
    get patient_consultations_path
    expect(response).to have_http_status(:forbidden)
  end

  it "links a patient without granting staff memberships and immediately enforces revocation" do
    user = create_authenticated_user(role: "guest")
    access = PatientAccess.create!(account: account, patient: patient, user: user, active: true, activated_at: Time.current)
    sign_in(user, portal: true)
    get patient_care_root_path, params: { patient_id: 999 }
    expect(response.body).to include(patient.name.split.first, "Your updates")
    get patient_care_record_path(section: "information")
    expect(response.body).to include(patient.name, "My information")
    expect(user.account_memberships).to be_empty
    expect(user.clinic_memberships).to be_empty
    get patient_patients_path
    expect(response).to have_http_status(:forbidden)
    access.update!(active: false)
    get patient_care_root_path
    expect(response).to have_http_status(:forbidden)
  end

  it "activates an invitation once and recovers credentials through a bounded reset token" do
    user = create_authenticated_user(role: "guest")
    access = PatientAccess.create!(account: account, patient: patient, user: user, requires_existing_password: false, invited_at: Time.current)
    token = access.generate_token_for(:activation)
    post "/patient/activate", params: { kind: "patient", token: token, password: "ChangedPatient123!", password_confirmation: "ChangedPatient123!" }
    expect(access.reload).to be_active
    expect(user.reload.authenticate("ChangedPatient123!")).to eq(user)
    get "/patient/activate", params: { kind: "patient", token: token }
    expect(response).to have_http_status(:not_found)
    expect do
      post "/patient/password", params: { email: user.email }
    end.to change { ActionMailer::Base.deliveries.size }.by(1)
    reset_url = ActionMailer::Base.deliveries.last.body.decoded.scan(%r{http[^\s]+}).first
    reset_token = CGI.parse(URI.parse(reset_url).query).fetch("token").first
    patch "/patient/password", params: { token: reset_token, password: "RecoveredPatient123!", password_confirmation: "RecoveredPatient123!" }
    expect(user.reload.authenticate("RecoveredPatient123!")).to eq(user)
    patch "/patient/password", params: { token: reset_token, password: "AnotherPatient123!", password_confirmation: "AnotherPatient123!" }
    expect(response).to have_http_status(:not_found)
  end

  it "retains the last practice administrator and prevents cross-clinic role grants" do
    admin = staff("administrator")
    sign_in(admin)
    membership = ClinicMembership.find_by!(user: admin, account: account)
    patch patient_staff_path(membership), params: { roles: ["physician"], active: "1", reason: "Change role" }
    expect(membership.reload.roles).to eq(["administrator"])
    other = Account.create!(name: "Other practice", account_type: "enterprise_merchant")
    other_member = ClinicMembership.create!(account: other, user: admin, roles: ["physician"])
    patch patient_staff_path(other_member), params: { roles: ["administrator"], active: "1", reason: "Denied" }
    expect(response).to have_http_status(:not_found)
    expect(other_member.reload.roles).to eq(["physician"])
  end
  it "requires the existing identity password before activating a shared account invitation" do
    user = create_authenticated_user(role: "guest")
    access = PatientAccess.create!(account: account, patient: patient, user: user, invited_at: Time.current, active: false)
    token = access.generate_token_for(:activation)
    post "/patient/activate", params: { kind: "patient", token: token, password: "AttackerChosen123!", password_confirmation: "AttackerChosen123!" }
    expect(response).to have_http_status(:unprocessable_content)
    expect(access.reload).not_to be_active
    expect(user.reload.authenticate("password123")).to eq(user)
    post "/patient/activate", params: { kind: "patient", token: token, current_password: "password123" }
    expect(response).to have_http_status(:see_other)
    expect(access.reload).to be_active
    expect(user.reload.authenticate("password123")).to eq(user)
    expect(response.headers["Referrer-Policy"]).to eq("same-origin")
  end
  it "resends an unactivated new patient identity without requiring its generated password" do
    physician = staff("physician")
    sign_in(physician)
    post patient_portal_invitations_path, params: { patient_id: patient.id, email: "pending-patient@example.org" }
    original = PatientAccess.sole
    token = original.generate_token_for(:activation)
    post patient_portal_invitations_path, params: { patient_id: patient.id, email: "pending-patient@example.org" }
    replacement = PatientAccess.order(:id).last
    expect(replacement).not_to be_requires_existing_password
    get "/patient/activate", params: { kind: "patient", token: token }
    expect(response).to have_http_status(:not_found)
    post "/patient/activate", params: { kind: "patient", token: replacement.generate_token_for(:activation), password: "FictionalResent123!", password_confirmation: "FictionalResent123!" }
    expect(replacement.reload).to be_active
  end

  it "can renew an expired pending staff invitation without adding duplicate memberships" do
    admin = staff("administrator")
    sign_in(admin)
    data = { email: "pending-clinician@example.org", first_name: "Fictional", last_name: "Pending", roles: ["physician"] }
    post patient_staff_index_path, params: data
    pending_user = User.find_by!(email: data[:email])
    grant = ClinicMembership.find_by!(account: account, user: pending_user)
    token = grant.generate_token_for(:activation)
    post patient_staff_index_path, params: data
    expect(response).to have_http_status(:created)
    expect(ClinicMembership.where(account: account, user: pending_user).count).to eq(1)
    expect(grant.reload).not_to be_requires_existing_password
    get "/patient/activate", params: { kind: "staff", token: token }
    expect(response).to have_http_status(:not_found)
  end
end
