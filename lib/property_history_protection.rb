module PropertyHistoryProtection
  TABLES = %w[property_documents maintenance_messages property_conditions property_payment_events].freeze
  def self.install(connection)
    if connection.adapter_name == "PostgreSQL"
      connection.execute <<~SQL
        CREATE OR REPLACE FUNCTION property_reject_history_change() RETURNS trigger LANGUAGE plpgsql AS $$
        BEGIN RAISE EXCEPTION 'Property history is append-only'; RETURN OLD; END; $$
      SQL
    end
    TABLES.select { |table| connection.table_exists?(table) }.each do |table|
      %w[UPDATE DELETE].each do |operation|
        name = "protect_#{table}_#{operation.downcase}"
        if connection.adapter_name == "PostgreSQL"
          connection.execute "DROP TRIGGER IF EXISTS #{name} ON #{table}"
          connection.execute "CREATE TRIGGER #{name} BEFORE #{operation} ON #{table} FOR EACH ROW EXECUTE FUNCTION property_reject_history_change()"
        else
          connection.execute "DROP TRIGGER IF EXISTS #{name}"
          connection.execute "CREATE TRIGGER #{name} BEFORE #{operation} ON #{table} BEGIN SELECT RAISE(ABORT, 'Property history is append-only'); END"
        end
      end
    end
  end
end
