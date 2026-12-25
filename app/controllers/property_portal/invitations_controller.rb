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
        if user
          provisioned_here = TenantAccess.where(account: property_account, user: user, requires_existing_password: false, activated_at: nil).exists? ||
            PropertyMembership.where(account: property_account, user: user, requires_existing_password: false, activated_at: nil).exists?
          used_identity = user.account_memberships.exists? || user.clinic_memberships.exists? || user.patient_accesses.exists? ||
            user.property_memberships.active.exists? || user.tenant_accesses.active.exists? ||
            user.property_memberships.where.not(activated_at: nil).exists? || user.tenant_accesses.where.not(activated_at: nil).exists?
          existing = false if provisioned_here && !used_identity
        end
        user ||= User.create!(email: email, first_name: @tenant&.name&.split&.first || params[:first_name], last_name: @tenant&.name&.split&.drop(1)&.join.presence || params[:last_name].presence || "Tenant", role: "guest", password: SecureRandom.hex(24))
        if @tenant
          raise ArgumentError, "This identity already has active tenant access" if TenantAccess.active.exists?(tenant: @tenant, user: user)
          TenantAccess.where(tenant: @tenant, active: false).where.not(invited_at: nil).find_each { |old| old.update!(invited_at: nil) }
          @grant = TenantAccess.create!(account: property_account, tenant: @tenant, user: user, active: false, invited_at: Time.current, requires_existing_password: existing)
          kind = "tenant"
        else
          @grant = PropertyMembership.find_or_initialize_by(account: property_account, user: user)
          raise ArgumentError, "This identity is already an active Property Manager" if @grant.persisted? && @grant.active?
          @grant.assign_attributes(active: false, invited_at: Time.current, requires_existing_password: existing)
          @grant.save!
          kind = "manager"
        end
        AuditLog.record!(actor: current_user, auditable: @grant, action: "property_access_invited", details: { changes: @grant.previous_changes })
        @activation_url = "/property/activate?kind=#{kind}&token=#{ERB::Util.url_encode(@grant.generate_token_for(:activation))}"
      end
      render :create, status: :created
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
