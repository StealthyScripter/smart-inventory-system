module PropertyPortal
  class PropertiesController < RecordsController
    private

    def load_definition
      @record_class = Property
      @fields = { name: :text, property_type: :property_type, address: :text, unit_number: :text, responsible_person: :text, occupancy_status: :occupancy_status, description: :textarea, notes: :textarea, archived: :checkbox }
      @collection_path = "/property/properties"
    end
  end
end
