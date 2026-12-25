module PropertyPortal
  class TenantLeasesController < BaseController
    before_action { head :forbidden if property_manager? }
    def index
      @leases = property_tenant.property_leases.where(account: property_account, released_to_tenants: true).where.not(status: "draft").order(start_date: :desc)
    end
    def show
      @lease = property_tenant.property_leases.where(account: property_account).find(params[:id])
      head :not_found unless PropertyVisibility.allowed?(@lease, property_tenant, current_user)
    end
  end
end
