module InventoryTillRecord
  extend ActiveSupport::Concern
  included do
    before_validation(on: :update) { raise ActiveRecord::ReadOnlyRecord, "Inventory till history is immutable" }
    before_destroy { throw :abort }
    validate do
      self.class.columns.select { |column| column.type == :decimal }.each do |column|
        raw = public_send("#{column.name}_before_type_cast")
        value = raw.is_a?(Numeric) ? raw.to_d.to_s("F") : raw.to_s
        errors.add(column.name, "must have at most two decimal places") unless value.match?(/\A-?\d+(?:\.\d{1,2})?\z/)
      end
    end
  end
end
