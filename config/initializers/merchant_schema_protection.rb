module MerchantSchemaProtectionDump
  private
  def trailer(stream)
    super
    if @connection.table_exists?(:store_sales)
      stream.puts
      stream.puts 'require Rails.root.join("lib/merchant_history_protection").to_s'
      stream.puts "MerchantHistoryProtection.install(ActiveRecord::Base.connection)"
    end
  end
end
ActiveSupport.on_load(:active_record) do
  ActiveRecord::SchemaDumper.prepend(MerchantSchemaProtectionDump)
end
