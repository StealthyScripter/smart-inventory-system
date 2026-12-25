module PropertyPortal
  class TenancyController < BaseController
    before_action { head :forbidden if property_manager? }
    def show
      @tenant = property_tenant
    end
    def update
      @tenant = property_tenant
      @tenant.transaction do
        if @tenant.update(params.require(:tenant).permit(:phone, :email, :emergency_contact, :lock_version))
          AuditLog.record!(actor: current_user, auditable: @tenant, action: "tenant_contact_updated", details: { changes: @tenant.previous_changes })
          redirect_to "/property/tenant", notice: "Contact information updated.", status: :see_other
        else
          render :show, status: :unprocessable_content
        end
      end
    rescue ActiveRecord::StaleObjectError
      @tenant.errors.add(:base, "Contact information changed. Reload before editing.")
      render :show, status: :conflict
    end
  end
end
