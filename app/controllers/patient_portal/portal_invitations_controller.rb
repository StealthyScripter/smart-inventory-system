module PatientPortal
  class PortalInvitationsController < BaseController
    before_action -> { require_clinic_permission(:demographics) }

    def create
      @patient = Patient.where(account: clinic_account).find(params[:patient_id])
      clinic_account.with_lock do
        raise ArgumentError, "Revoke the current portal identity before replacing it" if PatientAccess.active.exists?(patient: @patient)
        email = params.require(:email).strip.downcase
        raise ArgumentError, "Use a valid email address" unless email.match?(URI::MailTo::EMAIL_REGEXP)
        user = User.find_by("LOWER(email) = ?", email)
        existing_identity = clinic_invitation_requires_existing_password?(user)
        user ||= User.create!(email: email, first_name: @patient.name.split.first, last_name: @patient.name.split.drop(1).join.presence || "Patient", role: "guest", password: SecureRandom.hex(24))
        PatientAccess.where(patient: @patient, active: false).where.not(invited_at: nil).find_each do |old|
          old.update!(invited_at: nil)
          AuditLog.record!(actor: current_user, auditable: old, action: "portal_invitation_replaced")
        end
        access = PatientAccess.create!(account: clinic_account, patient: @patient, user: user, invited_at: Time.current, requires_existing_password: existing_identity)
        AuditLog.record!(actor: current_user, auditable: access, action: "portal_invited")
        @activation_url = "/patient/activate?kind=patient&token=#{ERB::Util.url_encode(access.generate_token_for(:activation))}"
      end
      render :created, status: :created
    rescue ActiveRecord::RecordInvalid, ArgumentError => error
      redirect_to "/patient/patients/#{@patient.id}", alert: error.message, status: :see_other
    end

    def destroy
      patient = Patient.where(account: clinic_account).find(params[:patient_id])
      clinic_account.with_lock do
        access = PatientAccess.where(patient: patient).find(params[:id])
        access.update!(active: false, invited_at: nil)
        AuditLog.record!(actor: current_user, auditable: access, action: "portal_access_revoked")
      end
      redirect_to "/patient/patients/#{patient.id}", status: :see_other
    end
  end
end
