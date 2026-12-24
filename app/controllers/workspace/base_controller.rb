module Workspace
  class BaseController < ApplicationController
    before_action :require_business_access
    helper_method :workspace_account, :workspace_modules

    private

    def workspace_account
      current_merchant_account
    end

    def require_business_access
      deployed_product = ENV["APP_PRODUCT"]
      required_product = controller_path.start_with?("property_portal/") ? "property" : "patient"
      if controller_path != "businesses" && deployed_product.present? && deployed_product != required_product
        return head :not_found
      end
      return redirect_to merchant_accounts_path if request.get? && !workspace_account && merchant_memberships.any?

      unless workspace_account && current_account_membership(workspace_account)&.role.in?(%w[owner admin manager])
        head :forbidden
      end
    end

    def workspace_modules
      if controller_path.start_with?("property_portal/")
        { "Properties" => "/property/properties", "Tenants" => "/property/tenants", "Rent" => "/property/rent_entries" }
      else
        { "Patients" => "/patient/patients", "Appointments" => "/patient/appointments", "Consultations" => "/patient/consultations" }
      end
    end
  end
end
