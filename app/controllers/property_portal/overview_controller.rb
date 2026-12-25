module PropertyPortal
  class OverviewController < BaseController
    def index
      if property_manager?
        @properties = Property.where(account: property_account)
        @leases = PropertyLease.where(account: property_account)
        @maintenance = MaintenanceRequest.where(account: property_account)
        @tenants = Tenant.where(account: property_account)
        @balances = RentEntry.where(account: property_account).sum(:amount_due) - RentEntry.where(account: property_account).sum(:amount_paid)
      else
        @property = property_tenant.property
        @rent = property_tenant.rent_entries.order(period: :desc)
      end
    end
  end
end
