module PropertyPortal
  class MaintenanceMessagesController < BaseController
    def create
      scope = MaintenanceRequest.where(account: property_account)
      scope = scope.where(tenant: property_tenant, property: property_tenant.property) unless property_manager?
      request_record = scope.find(params[:maintenance_request_id])
      message = request_record.maintenance_messages.new(account: property_account, author: current_user, body: params[:body], internal: property_manager? && params[:internal] == "1")
      if message.save
        redirect_to property_manager? ? property_maintenance_request_path(request_record, **manager_record_context_options(request_record)) : "/property/tenant/maintenance_requests/#{request_record.id}", notice: "Message recorded.", status: :see_other
      else
        redirect_to "/property", alert: message.errors.full_messages.join(". "), status: :see_other
      end
    end
  end
end
