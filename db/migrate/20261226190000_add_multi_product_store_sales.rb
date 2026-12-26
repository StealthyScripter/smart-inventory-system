require_relative "../../lib/merchant_history_protection"
class AddMultiProductStoreSales < ActiveRecord::Migration[8.1]
  def up
    create_table :store_sales do |t|
      t.references :account, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.references :location, null: false, foreign_key: true
      t.references :merchant_customer, foreign_key: true
      t.string :customer_name
      t.string :reference, null: false
      t.string :submission_token, null: false
      t.string :request_fingerprint, null: false
      t.string :currency, null: false
      t.decimal :total_amount, precision: 14, scale: 2, null: false
      t.datetime :transaction_date, null: false
      t.timestamps
    end
    add_index :store_sales, :reference, unique: true
    add_index :store_sales, [:account_id, :submission_token], unique: true
    add_check_constraint :store_sales, "total_amount >= 0 AND total_amount < 100000000", name: "store_sale_total_valid"
    add_reference :sales_transactions, :store_sale, foreign_key: true
    add_column :sales_transactions, :product_name, :string
    add_column :sales_transactions, :product_sku, :string
    add_index :sales_transactions, [:store_sale_id, :product_id], unique: true
    MerchantHistoryProtection.install(connection)
  end
  def down
    raise ActiveRecord::IrreversibleMigration, "Completed sales and receipts must be preserved"
  end
end
