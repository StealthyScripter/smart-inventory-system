module PatientPortal
  class StaffController < BaseController
    before_action -> { require_clinic_permission(:administration) }

    def index
      load_staff
    end

    def create
      clinic_account.with_lock do
        email = params.require(:email).strip.downcase
        raise ArgumentError, "Use a valid email address" unless email.match?(URI::MailTo::EMAIL_REGEXP)
        user = User.find_by("LOWER(email) = ?", email)
        existing_identity = clinic_invitation_requires_existing_password?(user)
        user ||= User.create!(email: email, first_name: params[:first_name], last_name: params[:last_name], role: "guest", password: SecureRandom.hex(24))
        @membership = ClinicMembership.find_or_initialize_by(account: clinic_account, user: user)
        raise ArgumentError, "This identity already has active clinical staff access" if @membership.persisted? && @membership.active?
        @membership.assign_attributes(roles: Array(params[:roles]).reject(&:blank?), active: false, invited_at: Time.current, requires_existing_password: existing_identity)
        @membership.save!
        AuditLog.record!(actor: current_user, auditable: @membership, action: "clinic_staff_invited", details: { changes: @membership.previous_changes })
        @activation_url = "/patient/activate?kind=staff&token=#{ERB::Util.url_encode(@membership.generate_token_for(:activation))}"
      end
      load_staff
      render :index, status: :created
    rescue ActiveRecord::RecordInvalid, ArgumentError => error
      flash.now[:alert] = error.message
      load_staff
      render :index, status: :unprocessable_content
    end

    def update
      return head :unprocessable_content if params[:reason].blank?
      clinic_account.with_lock do
        membership = ClinicMembership.where(account: clinic_account).find(params[:id])
        membership.roles = Array(params[:roles]).reject(&:blank?)
        membership.active = params[:active] == "1"
        membership.invited_at = nil unless membership.active?
        membership.save!
        AuditLog.record!(actor: current_user, auditable: membership, action: "clinic_staff_access_changed", details: { changes: membership.previous_changes, reason: params[:reason] })
      end
      redirect_to "/patient/staff", status: :see_other
    rescue ActiveRecord::RecordInvalid => error
      redirect_to "/patient/staff", status: :see_other, alert: error.record.errors.full_messages.to_sentence
    end

    private

    def load_staff
      @staff = ClinicMembership.where(account: clinic_account).includes(:user).order(:id)
    end
  end
end
