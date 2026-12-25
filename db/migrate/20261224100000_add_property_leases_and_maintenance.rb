require_relative "../../lib/property_history_protection"
class AddPropertyLeasesAndMaintenance < ActiveRecord::Migration[8.1]
  def up
    create_table :property_leases do |t|
      t.references :account, null: false, foreign_key: true
      t.references :property, null: false, foreign_key: true
      t.references :previous, foreign_key: { to_table: :property_leases }
      t.string :identifier, null: false
      t.date :start_date, null: false
      t.date :end_date, null: false
      t.decimal :monthly_rent, precision: 12, scale: 2, null: false
      t.decimal :security_deposit, precision: 12, scale: 2, null: false, default: 0
      t.string :currency, null: false
      t.integer :rent_due_day, null: false, default: 1
      t.string :status, null: false, default: "draft"
      t.boolean :released_to_tenants, null: false, default: false
      t.text :notes
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end
    add_index :property_leases, :identifier, unique: true
    add_index :property_leases, [:id, :property_id, :account_id], unique: true, name: "index_lease_property_owner"
    add_foreign_key :property_leases, :properties, column: [:property_id, :account_id], primary_key: [:id, :account_id], name: "fk_lease_property_owner"
    create_table :property_lease_tenants do |t|
      t.references :account, null: false, foreign_key: true
      t.references :property_lease, null: false, foreign_key: true
      t.references :tenant, null: false, foreign_key: true
      t.timestamps
    end
    add_index :property_lease_tenants, [:property_lease_id, :tenant_id], unique: true, name: "index_lease_tenancy_unique"
    add_foreign_key :property_lease_tenants, :tenants, column: [:tenant_id, :account_id], primary_key: [:id, :account_id], name: "fk_lease_tenant_owner"
    create_table :maintenance_requests do |t|
      t.references :account, null: false, foreign_key: true
      t.references :property, null: false, foreign_key: true
      t.references :tenant, foreign_key: true
      t.references :reporter, null: false, foreign_key: { to_table: :users }
      t.references :responsible_user, foreign_key: { to_table: :users }
      t.string :title, null: false
      t.text :description, null: false
      t.string :category, null: false, default: "general"
      t.date :reported_on, null: false
      t.string :contact_channel, null: false
      t.string :status, null: false, default: "submitted"
      t.date :resolved_on
      t.text :resolution_notes
      t.text :internal_notes
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end
    add_index :maintenance_requests, [:id, :property_id, :account_id], unique: true, name: "index_maintenance_property_owner"
    add_foreign_key :maintenance_requests, :properties, column: [:property_id, :account_id], primary_key: [:id, :account_id], name: "fk_maintenance_property_owner"
    add_foreign_key :maintenance_requests, :tenants, column: [:tenant_id, :account_id], primary_key: [:id, :account_id], name: "fk_maintenance_tenant_owner"
    create_table :maintenance_messages do |t|
      t.references :account, null: false, foreign_key: true
      t.references :maintenance_request, null: false, foreign_key: true
      t.references :author, null: false, foreign_key: { to_table: :users }
      t.text :body, null: false
      t.boolean :internal, null: false, default: false
      t.timestamps
    end
    create_table :property_documents do |t|
      t.references :account, null: false, foreign_key: true
      t.references :record, polymorphic: true, null: false
      t.references :uploader, null: false, foreign_key: { to_table: :users }
      t.string :label
      t.timestamps
    end
    PropertyHistoryProtection.install(connection)
  end
  def down
    raise ActiveRecord::IrreversibleMigration, "Preserve lease and maintenance history"
  end
end
