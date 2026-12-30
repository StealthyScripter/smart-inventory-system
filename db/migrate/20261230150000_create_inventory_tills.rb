class CreateInventoryTills < ActiveRecord::Migration[8.1]
  def change
    create_table :inventory_till_sessions do |t|
      t.references :account, null: false, foreign_key: true
      t.references :location, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.decimal :opening_float, precision: 12, scale: 2, null: false
      t.datetime :opened_at, null: false
      t.string :submission_token, null: false
      t.timestamps
    end
    add_index :inventory_till_sessions, [:account_id, :submission_token], unique: true, name: "idx_inventory_till_open_token"
    add_index :inventory_till_sessions, [:id, :account_id, :location_id, :user_id], unique: true, name: "idx_inventory_till_identity"
    add_index :store_sales, [:id, :account_id, :location_id, :user_id], unique: true, name: "idx_inventory_sale_identity"
    create_table :inventory_sale_payments do |t|
      t.references :account, null: false, foreign_key: true
      t.references :location, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.references :store_sale, null: false, foreign_key: true, index: { unique: true }
      t.references :inventory_till_session, null: false, foreign_key: true
      t.string :payment_method, null: false
      t.string :request_fingerprint, null: false
      [:amount, :tendered, :change_given].each { |name| t.decimal name, precision: 12, scale: 2, null: false }
      t.timestamps
    end
    add_foreign_key :inventory_sale_payments, :inventory_till_sessions,
      column: [:inventory_till_session_id, :account_id, :location_id, :user_id], primary_key: [:id, :account_id, :location_id, :user_id], name: "fk_inventory_payment_till_scope"
    add_foreign_key :inventory_sale_payments, :store_sales,
      column: [:store_sale_id, :account_id, :location_id, :user_id], primary_key: [:id, :account_id, :location_id, :user_id], name: "fk_inventory_payment_sale_scope"
    create_table :inventory_till_counts do |t|
      t.references :account, null: false, foreign_key: true
      t.references :location, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.references :inventory_till_session, null: false, foreign_key: true, index: { unique: true }
      [:net_cash_sales, :cash_added, :cash_removed, :expected_cash, :counted_cash, :variance].each { |name| t.decimal name, precision: 12, scale: 2, null: false }
      t.datetime :counted_at, null: false
      t.string :submission_token, null: false
      t.text :notes
      t.timestamps
    end
    add_foreign_key :inventory_till_counts, :inventory_till_sessions,
      column: [:inventory_till_session_id, :account_id, :location_id, :user_id], primary_key: [:id, :account_id, :location_id, :user_id], name: "fk_inventory_count_till_scope"
    add_check_constraint :inventory_till_sessions, "opening_float >= 0", name: "inventory_float_nonnegative"
    add_check_constraint :inventory_sale_payments, "amount >= 0 AND tendered >= amount AND change_given = tendered - amount AND payment_method IN ('cash', 'card', 'mobile_money') AND (payment_method = 'cash' OR change_given = 0)", name: "inventory_payment_balances"
    add_check_constraint :inventory_till_counts, "cash_added >= 0 AND cash_removed >= 0 AND counted_cash >= 0 AND net_cash_sales >= 0 AND expected_cash >= 0 AND variance = counted_cash - expected_cash", name: "inventory_count_balances"
    reversible do |dir|
      dir.up do
        require Rails.root.join("lib/inventory_till_history_protection").to_s
        InventoryTillHistoryProtection.install(connection)
      end
      dir.down do
        raise ActiveRecord::IrreversibleMigration, "Inventory payment and till history must be preserved; use a verified backup recovery."
      end
    end
  end
end
