module PropertyPortal
  class TenantsController < Workspace::RecordsController
    private

    def load_definition
      @record_class = Tenant
      @fields = { property_id: Property, name: :text, phone: :text, email: :email, active: :checkbox }
      @collection_path = "/property/tenants"
    end
  end
end
