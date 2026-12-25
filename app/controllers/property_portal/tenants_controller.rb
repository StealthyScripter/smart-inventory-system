module PropertyPortal
  class TenantsController < RecordsController
    private

    def load_definition
      @record_class = Tenant
      @fields = { property_id: Property, first_name: :text, last_name: :text, name: :text, phone: :text, email: :email, emergency_contact: :text, move_in_date: :date, move_out_date: :date, status: :tenant_status, notes: :textarea, active: :checkbox }
      @collection_path = "/property/tenants"
    end
  end
end
