require Rails.root.join("lib/inventory_till_history_protection").to_s
module InventoryTillSchemaProtection
  private
  def trailer(stream)
    super
    return unless @connection.table_exists?(:inventory_till_sessions)
    stream.puts "\nrequire Rails.root.join(\"lib/inventory_till_history_protection\").to_s"
    stream.puts "InventoryTillHistoryProtection.install(ActiveRecord::Base.connection)"
  end
end
ActiveSupport.on_load(:active_record) { ActiveRecord::SchemaDumper.prepend(InventoryTillSchemaProtection) }
