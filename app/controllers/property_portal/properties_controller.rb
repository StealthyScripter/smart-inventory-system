module PropertyPortal
  class PropertiesController < Workspace::RecordsController
    private

    def load_definition
      @record_class = Property
      @fields = { name: :text, address: :text }
      @collection_path = "/property/properties"
    end
  end
end
