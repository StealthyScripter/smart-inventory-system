module PropertyUnitProtection
  def self.install(connection)
    return unless connection.table_exists?(:property_units)
    if connection.adapter_name == "PostgreSQL"
      connection.execute <<~SQL
        CREATE OR REPLACE FUNCTION property_preserve_unit_identity() RETURNS trigger LANGUAGE plpgsql AS $$
        BEGIN
          IF TG_OP = 'DELETE' THEN RAISE EXCEPTION 'Retain property unit history'; END IF;
          IF NEW.property_id <> OLD.property_id OR NEW.account_id <> OLD.account_id OR NEW.identifier <> OLD.identifier OR NEW.default_unit <> OLD.default_unit THEN
            RAISE EXCEPTION 'Unit identity is immutable';
          END IF;
          RETURN NEW;
        END; $$;
        DROP TRIGGER IF EXISTS preserve_property_unit ON property_units;
        CREATE TRIGGER preserve_property_unit BEFORE UPDATE OR DELETE ON property_units FOR EACH ROW EXECUTE FUNCTION property_preserve_unit_identity();
      SQL
    else
      connection.execute "CREATE TRIGGER IF NOT EXISTS preserve_property_unit_delete BEFORE DELETE ON property_units BEGIN SELECT RAISE(ABORT, 'Retain property unit history'); END"
      connection.execute "CREATE TRIGGER IF NOT EXISTS preserve_property_unit_update BEFORE UPDATE ON property_units WHEN NEW.property_id != OLD.property_id OR NEW.account_id != OLD.account_id OR NEW.identifier != OLD.identifier OR NEW.default_unit != OLD.default_unit BEGIN SELECT RAISE(ABORT, 'Unit identity is immutable'); END"
    end
    %w[tenants property_leases rent_entries maintenance_requests property_conditions].each do |table|
      next unless connection.table_exists?(table) && connection.column_exists?(table, :property_unit_id)
      if connection.adapter_name == "PostgreSQL"
        connection.execute <<~SQL
          CREATE OR REPLACE FUNCTION property_preserve_record_unit() RETURNS trigger LANGUAGE plpgsql AS $$
          BEGIN
            IF NEW.property_unit_id IS DISTINCT FROM OLD.property_unit_id OR NEW.property_id <> OLD.property_id OR NEW.account_id <> OLD.account_id THEN
              RAISE EXCEPTION 'Historical unit association is immutable';
            END IF;
            RETURN NEW;
          END; $$;
          DROP TRIGGER IF EXISTS preserve_#{table}_unit ON #{table};
          CREATE TRIGGER preserve_#{table}_unit BEFORE UPDATE ON #{table} FOR EACH ROW EXECUTE FUNCTION property_preserve_record_unit();
        SQL
      else
        connection.execute "CREATE TRIGGER IF NOT EXISTS preserve_#{table}_unit BEFORE UPDATE ON #{table} WHEN NEW.property_unit_id IS NOT OLD.property_unit_id OR NEW.property_id != OLD.property_id OR NEW.account_id != OLD.account_id BEGIN SELECT RAISE(ABORT, 'Historical unit association is immutable'); END"
      end
    end
  end
end
