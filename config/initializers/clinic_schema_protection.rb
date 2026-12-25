# Ruby schema dumps cannot otherwise retain custom triggers. Install them when the
# generated schema is explicitly loaded, never during a normal application request.
module ClinicSchemaProtectionDump
  private

  def trailer(stream)
    super
    if @connection.table_exists?(:patient_observations) && @connection.column_exists?(:patient_observations, :original_value)
      stream.puts
      stream.puts 'require Rails.root.join("lib/clinic_history_protection").to_s'
      stream.puts "ClinicHistoryProtection.install(ActiveRecord::Base.connection)"
    end
  end
end

ActiveSupport.on_load(:active_record) do
  ActiveRecord::SchemaDumper.prepend(ClinicSchemaProtectionDump)
end
