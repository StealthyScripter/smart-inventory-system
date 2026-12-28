module PropertySchemaProtectionDump
  private
  def trailer(stream)
    super
    if @connection.table_exists?(:property_units)
      stream.puts 'require Rails.root.join("lib/property_unit_protection").to_s'
      stream.puts "PropertyUnitProtection.install(ActiveRecord::Base.connection)"
    end
    if @connection.table_exists?(:property_documents)
      stream.puts
      stream.puts 'require Rails.root.join("lib/property_history_protection").to_s'
      stream.puts "PropertyHistoryProtection.install(ActiveRecord::Base.connection)"
    end
  end
end
ActiveSupport.on_load(:active_record) do
  ActiveRecord::SchemaDumper.prepend(PropertySchemaProtectionDump)
end
