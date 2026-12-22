# Operates only on a disposable SQLite copy. Original locations remain for legacy
# staff assignments. No automatic reassignment of people, prices, or orders.
class LocationSplitRehearsal
  class UnresolvedOwnership < StandardError; end

  def self.call
    config = ApplicationRecord.connection_db_config
    raise ArgumentError, "Use the isolated test rehearsal copy" unless Rails.env.test?

    sqlite_path = Rails.root.join(config.database).realpath if config.adapter == "sqlite3"
    fixture = sqlite_path == Rails.root.join("storage/test.sqlite3") ||
      (config.adapter == "postgresql" && config.database.end_with?("_test"))
    unless sqlite_path == Rails.root.join("tmp/f1-rehearsal.sqlite3") || (fixture && ApplicationRecord.connection.transaction_open?)
      raise ArgumentError, "Unexpected database"
    end

    ApplicationRecord.transaction(requires_new: true) { new.split }
  end

  private_class_method :new

  def split
    @mapping = {}
    issues = InventoryReadinessAudit.call[:issues].except(:unassigned_locations)
    raise UnresolvedOwnership, issues.select { |_, ids| ids.any? }.keys.join(", ") if issues.values.any?(&:any?)

    StockLevel.includes(:location, :product).find_each do |level|
      target = target_id(level, level.location)
      level.update!(location_id: target) if target != level.location_id
    end
    StockMovement.includes(:source_location, :destination_location, :product).find_each do |movement|
      movement.source_location_id = target_id(movement, movement.source_location) if movement.source_location
      movement.destination_location_id = target_id(movement, movement.destination_location) if movement.destination_location
      movement.save! if movement.changed?
    end
    @mapping.map { |(original, account), id| { original_id: original, account_id: account, location_id: id } }
  end

  private

  def target_id(record, location)
    owner = record.account_id
    unless owner && owner == record.product.account_id && (location.account_id.nil? || location.account_id == owner)
      raise UnresolvedOwnership, "#{record.class} ##{record.id} has ambiguous ownership"
    end
    return location.id if location.account_id

    @mapping[[location.id, owner]] ||= begin
      # Skip the create callback. It would invent zero balances for unrelated products.
      Location.insert_all!([{
        name: "#{location.name} (merchant #{owner})", address: location.address, account_id: owner
      }], returning: %w[id]).rows.first.first
    end
  end
end
