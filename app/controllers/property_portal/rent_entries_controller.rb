module PropertyPortal
  class RentEntriesController < Workspace::RecordsController
    private

    def load_definition
      @record_class = RentEntry
      @fields = { tenant_id: Tenant, period: :date, amount_due: :money, amount_paid: :money }
      @collection_path = "/property/rent_entries"
    end
  end
end
