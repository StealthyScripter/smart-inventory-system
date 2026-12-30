# Read-only release gate; never migrates, seeds or changes schema.
raise "Use the production pilot profile" unless Rails.env.production? && ENV["PILOT_DEPLOYMENT"] == "1"
ActiveRecord::Migration.check_pending_migrations
%w[cache queue cable].each do |name|
  configuration = ActiveRecord::Base.configurations.configs_for(env_name: Rails.env, name: name)
  original = ActiveRecord::Base.connection_db_config
  begin
    ActiveRecord::Base.establish_connection(configuration)
    raise "Missing #{name} schema" if ActiveRecord::Base.connection.tables.empty?
  ensure
    ActiveRecord::Base.establish_connection(original)
  end
end
puts "Primary migrations current; cache, queue and cable schemas present."
