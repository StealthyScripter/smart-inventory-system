module PropertyPortal
  class TenantPaymentsController < BaseController
    before_action { head :forbidden if property_manager? }
    def index
      @charges = property_tenant.rent_entries.where(account: property_account).order(period: :desc)
    end
    def show
      @charge = property_tenant.rent_entries.where(account: property_account).find(params[:id])
    end
  end
end
