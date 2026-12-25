class AddExplicitPropertyAccess < ActiveRecord::Migration[8.1]
  def up
    add_column :users, :property_session_version, :integer, null: false, default: 0
    create_table :property_memberships do |t|
      t.references :account, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.boolean :active, null: false, default: true
      t.datetime :invited_at
      t.datetime :activated_at
      t.boolean :requires_existing_password, null: false, default: true
      t.timestamps
    end
    add_index :property_memberships, [:account_id, :user_id], unique: true
    create_table :tenant_accesses do |t|
      t.references :account, null: false, foreign_key: true
      t.references :tenant, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.boolean :active, null: false, default: false
      t.datetime :invited_at
      t.datetime :activated_at
      t.boolean :requires_existing_password, null: false, default: true
      t.timestamps
    end
    add_index :tenant_accesses, [:tenant_id, :user_id], unique: true, where: "active = TRUE", name: "index_active_tenant_identity"
    add_column :properties, :identifier, :string
    add_column :properties, :property_type, :string, null: false, default: "other"
    add_column :properties, :unit_number, :string
    add_column :properties, :responsible_person, :string
    add_column :properties, :occupancy_status, :string, null: false, default: "unknown"
    add_column :properties, :description, :text
    add_column :properties, :notes, :text
    add_column :properties, :archived, :boolean, null: false, default: false
    execute "UPDATE properties SET identifier = 'PROP-' || id"
    change_column_null :properties, :identifier, false
    add_index :properties, :identifier, unique: true
    add_index :properties, [:id, :account_id], unique: true
    %i[first_name last_name emergency_contact].each { |name| add_column :tenants, name, :string }
    add_column :tenants, :move_in_date, :date
    add_column :tenants, :move_out_date, :date
    add_column :tenants, :status, :string, null: false, default: "active"
    add_column :tenants, :notes, :text
    execute "UPDATE tenants SET status = 'inactive' WHERE active = FALSE"
    add_index :tenants, [:id, :account_id], unique: true
    add_foreign_key :tenants, :properties, column: [:property_id, :account_id], primary_key: [:id, :account_id], name: "fk_tenant_property_owner"
    add_foreign_key :tenant_accesses, :tenants, column: [:tenant_id, :account_id], primary_key: [:id, :account_id], name: "fk_tenant_access_owner"
    execute <<~SQL
      INSERT INTO property_memberships(account_id, user_id, active, activated_at, created_at, updated_at)
      SELECT am.account_id, am.user_id, TRUE, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
      FROM account_memberships am JOIN accounts a ON a.id = am.account_id
      WHERE am.active = TRUE AND a.status = 'active' AND am.role IN ('owner', 'admin', 'manager')
        AND am.account_id IN (SELECT account_id FROM properties)
    SQL
  end
  def down
    raise ActiveRecord::IrreversibleMigration, "Preserve explicit tenancy access and property records"
  end
end
