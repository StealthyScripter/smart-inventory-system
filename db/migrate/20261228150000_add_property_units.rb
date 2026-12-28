class AddPropertyUnits < ActiveRecord::Migration[8.1]
  def up
    create_table :property_units do |t|
      t.references :account, null: false, foreign_key: true
      t.references :property, null: false
      t.string :identifier, null: false
      t.string :name, null: false
      t.string :occupancy_status, null: false, default: "unknown"
      t.decimal :rental_amount, precision: 12, scale: 2
      t.boolean :standalone, null: false, default: false
      t.boolean :default_unit, null: false, default: false
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end
    add_index :property_units, :identifier, unique: true
    add_index :property_units, [:property_id, :name], unique: true
    add_index :property_units, :property_id, unique: true, where: "default_unit = true", name: "one_default_property_unit"
    add_index :property_units, [:id, :property_id, :account_id], unique: true, name: "property_unit_identity"
    add_foreign_key :property_units, :properties, column: [:property_id, :account_id], primary_key: [:id, :account_id], name: "unit_property_owner"
    add_check_constraint :property_units, "occupancy_status IN ('occupied','vacant','unknown')", name: "unit_occupancy_valid"
    add_check_constraint :property_units, "rental_amount IS NULL OR (rental_amount >= 0 AND rental_amount < 10000000000)", name: "unit_rent_valid"
    # Deterministic compatibility units. No historical row or foreign key is rewritten.
    select_all("SELECT id, account_id, unit_number, occupancy_status FROM properties ORDER BY id").each do |row|
      name = row["unit_number"].presence || "Whole property"
      now = connection.quote(Time.current)
      execute "INSERT INTO property_units (account_id, property_id, identifier, name, occupancy_status, standalone, default_unit, created_at, updated_at) VALUES (#{row['account_id'].to_i}, #{row['id'].to_i}, #{connection.quote("UNIT-LEGACY-#{row['id']}")}, #{connection.quote(name)}, #{connection.quote(row['occupancy_status'])}, TRUE, TRUE, #{now}, #{now})"
    end
    %i[tenants property_leases rent_entries maintenance_requests property_conditions].each do |table|
      add_reference table, :property_unit, null: true
      add_foreign_key table, :property_units, column: [:property_unit_id, :property_id, :account_id], primary_key: [:id, :property_id, :account_id], name: "#{table}_unit_owner"
    end
    PropertyHistoryProtection.install(connection)
    PropertyUnitProtection.install(connection)
  end

  def down
    raise ActiveRecord::IrreversibleMigration, "Preserve unit occupancy and financial history"
  end
end
