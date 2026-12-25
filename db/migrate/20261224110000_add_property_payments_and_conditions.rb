require_relative "../../lib/property_history_protection"
class AddPropertyPaymentsAndConditions < ActiveRecord::Migration[8.1]
  def up
    add_reference :rent_entries, :property, foreign_key: true
    add_reference :rent_entries, :property_lease, foreign_key: true
    add_column :rent_entries, :charge_type, :string, null: false, default: "rent"
    add_column :rent_entries, :currency, :string
    add_column :rent_entries, :due_on, :date
    add_column :rent_entries, :notes, :text
    execute "UPDATE rent_entries SET property_id = (SELECT property_id FROM tenants WHERE tenants.id = rent_entries.tenant_id), currency = (SELECT currency FROM accounts WHERE accounts.id = rent_entries.account_id)"
    change_column_null :rent_entries, :property_id, false
    change_column_null :rent_entries, :currency, false
    remove_index :rent_entries, [:tenant_id, :period]
    add_index :rent_entries, [:tenant_id, :period, :charge_type], unique: true, name: "index_property_charge_period"
    add_index :rent_entries, [:id, :tenant_id, :account_id, :property_id], unique: true, name: "index_rent_entry_owner"
    add_foreign_key :rent_entries, :tenants, column: [:tenant_id, :account_id], primary_key: [:id, :account_id], name: "fk_rent_tenant_owner"
    add_foreign_key :rent_entries, :properties, column: [:property_id, :account_id], primary_key: [:id, :account_id], name: "fk_rent_property_owner"
    add_foreign_key :rent_entries, :property_leases, column: [:property_lease_id, :property_id, :account_id], primary_key: [:id, :property_id, :account_id], name: "fk_rent_lease_owner"
    create_table :property_payment_events do |t|
      t.references :account, null: false, foreign_key: true
      t.references :tenant, null: false, foreign_key: true
      t.references :property, null: false, foreign_key: true
      t.references :rent_entry, null: false, foreign_key: true
      t.references :recorder, foreign_key: { to_table: :users }
      t.string :event_type, null: false
      t.decimal :amount, precision: 12, scale: 2, null: false
      t.string :currency, null: false
      t.date :received_on
      t.string :payment_method
      t.string :reference
      t.string :submission_token
      t.text :reason
      t.timestamps
    end
    add_index :property_payment_events, [:account_id, :submission_token], unique: true, where: "submission_token IS NOT NULL", name: "index_property_receipt_token"
    add_foreign_key :property_payment_events, :rent_entries, column: [:rent_entry_id, :tenant_id, :account_id, :property_id], primary_key: [:id, :tenant_id, :account_id, :property_id], name: "fk_property_receipt_owner"
    execute <<~SQL
      INSERT INTO property_payment_events(account_id, tenant_id, property_id, rent_entry_id, event_type, amount, currency, reason, created_at, updated_at)
      SELECT account_id, tenant_id, property_id, id, 'legacy_opening', amount_paid, currency,
        'Preserved legacy cumulative amount; receipt date and recording staff unavailable', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
      FROM rent_entries WHERE amount_paid <> 0
    SQL
    create_table :property_conditions do |t|
      t.references :account, null: false, foreign_key: true
      t.references :property, null: false, foreign_key: true
      t.references :tenant, foreign_key: true
      t.references :property_lease, foreign_key: true
      t.references :previous, foreign_key: { to_table: :property_conditions }
      t.references :reporter, null: false, foreign_key: { to_table: :users }
      t.date :inspection_date, null: false
      t.string :record_type, null: false
      t.string :area, null: false
      t.string :item
      t.string :condition, null: false
      t.text :description, null: false
      t.text :damage_description
      t.text :notes
      t.text :internal_notes
      t.string :repair_status, null: false, default: "not_applicable"
      t.decimal :repair_cost, precision: 12, scale: 2
      t.boolean :tenant_reported, null: false, default: false
      t.boolean :released_to_tenants, null: false, default: false
      t.text :follow_up_reason
      t.timestamps
    end
    add_index :property_conditions, [:id, :property_id, :account_id], unique: true, name: "index_property_condition_owner"
    add_foreign_key :property_conditions, :properties, column: [:property_id, :account_id], primary_key: [:id, :account_id], name: "fk_condition_property_owner"
    add_foreign_key :property_conditions, :tenants, column: [:tenant_id, :account_id], primary_key: [:id, :account_id], name: "fk_condition_tenant_owner"
    add_foreign_key :property_conditions, :property_leases, column: [:property_lease_id, :property_id, :account_id], primary_key: [:id, :property_id, :account_id], name: "fk_condition_lease_owner"
    add_foreign_key :property_conditions, :property_conditions, column: [:previous_id, :property_id, :account_id], primary_key: [:id, :property_id, :account_id], name: "fk_condition_previous_owner"
    add_check_constraint :property_conditions, "previous_id IS NULL OR previous_id < id", name: "property_condition_acyclic"
    PropertyHistoryProtection.install(connection)
  end
  def down
    raise ActiveRecord::IrreversibleMigration, "Preserve payment and condition history"
  end
end
