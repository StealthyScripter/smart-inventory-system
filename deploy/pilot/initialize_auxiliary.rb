# One-time empty PostgreSQL cache/queue/cable bootstrap; NEVER loads primary schema or seeds.
raise "Use the opt-in production pilot profile" unless Rails.env.production? && ENV["PILOT_DEPLOYMENT"] == "1"
original = ActiveRecord::Base.connection_db_config
configs = %w[cache queue cable].to_h do |name|
  [name, ActiveRecord::Base.configurations.configs_for(env_name: Rails.env, name: name)]
end
begin
  configs.each do |name, config|
    raise "Missing PostgreSQL #{name} configuration" unless config&.adapter == "postgresql"
    raise "Auxiliary database cannot be primary" if config.configuration_hash.values_at(:host, :port, :database) == original.configuration_hash.values_at(:host, :port, :database)
    ActiveRecord::Base.establish_connection(config)
    raise "Refusing nonempty #{name} database" if ActiveRecord::Base.connection.tables.any?
  end
  configs.each do |name, config|
    ActiveRecord::Base.establish_connection(config)
    ActiveRecord::Schema.verbose = false
    load Rails.root.join("db/#{name}_schema.rb")
    puts "Initialized empty #{name} PostgreSQL schema"
  end
ensure
  ActiveRecord::Base.establish_connection(original)
end
