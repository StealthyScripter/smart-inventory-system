module PropertyPortal
  class OverviewController < BaseController
    def index
      return redirect_to property_projects_path, status: :see_other if property_manager?
      @property = property_tenant.property
      @rent = property_tenant.rent_entries.order(period: :desc)
    end
  end
end
