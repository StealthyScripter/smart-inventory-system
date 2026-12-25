module PropertyPortal
  class InvitationsController < BaseController
    before_action :require_property_manager
    def create
      @tenant = Tenant.where(account: property_account).find(params[:tenant_id]) if params[:tenant_id].present?
      property_account.with_lock do
        email = params.require(:email).strip.downcase
        raise ArgumentError, "Enter a valid email" unless email.match?(URI::MailTo::EMAIL_REGEXP)
        user = User.find_by("LOWER(email) = ?", email)
        existing = user.present?
        user ||= User.create!(email: email, first_name: @tenant&.name&.split&.first || params[:first_name], last_name: @tenant&.name&.split&.drop(1)&.join.presence || params[:last_name].presence || "Tenant", role: "guest", password: SecureRandom.hex(24))
        if @tenant
          TenantAccess.where(tenant: @tenant, active: false).where.not(invited_at: nil).find_each { |old| old.update!(invited_at: nil) }
          @grant = TenantAccess.create!(account: property_account, tenant: @tenant, user: user, active: false, invited_at: Time.current, requires_existing_password: existing)
          kind = "tenant"
        else
          @grant = PropertyMembership.create!(account: property_account, user: user, active: false, invited_at: Time.current, requires_existing_password: existing)
          kind = "manager"
        end
        AuditLog.record!(actor: current_user, auditable: @grant, action: "property_access_invited")
        @activation_url = "/property/activate?kind=#{kind}&token=#{ERB::Util.url_encode(@grant.generate_token_for(:activation))}"
      end
    rescue ActiveRecord::RecordInvalid, ArgumentError => error
      redirect_to "/property", alert: error.message, status: :see_other
    end
    def destroy
      property_account.with_lock do
        scope = params[:kind] == "tenant" ? TenantAccess : PropertyMembership
        grant = scope.where(account: property_account).find(params[:id])
        grant.update!(active: false, invited_at: nil)
        AuditLog.record!(actor: current_user, auditable: grant, action: "property_access_revoked")
      end
      redirect_to "/property", notice: "Access revoked.", status: :see_other
    rescue ActiveRecord::RecordInvalid => error
      redirect_to "/property", alert: error.message, status: :see_other
    end
  end
end
