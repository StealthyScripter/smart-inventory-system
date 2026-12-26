class AddPartialPurchaseReceipts < ActiveRecord::Migration[8.0]
  def change
    add_reference :purchase_orders, :receiving_location, foreign_key: { to_table: :locations }
    create_table :purchase_receipts do |t|
      t.references :purchase_order, null: false, foreign_key: true
      t.references :account, foreign_key: true
      t.references :location, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :reference, null: false
      t.string :submission_token, null: false
      t.string :request_fingerprint, null: false
      t.datetime :received_at, null: false
      t.timestamps
    end
    add_index :purchase_receipts, [:purchase_order_id, :submission_token], unique: true, name: "purchase_receipt_retry"
    add_index :purchase_receipts, :reference, unique: true
    create_table :purchase_receipt_lines do |t|
      t.references :purchase_receipt, null: false, foreign_key: true
      t.references :purchase_order_item, null: false, foreign_key: true
      t.integer :quantity, null: false
      t.decimal :unit_cost, precision: 14, scale: 2
      t.timestamps
    end
    add_index :purchase_receipt_lines, [:purchase_receipt_id, :purchase_order_item_id], unique: true, name: "purchase_receipt_line_unique"
    add_check_constraint :purchase_receipt_lines, "quantity > 0", name: "purchase_receipt_quantity_positive"
    reversible do |direction|
      direction.up do
        require Rails.root.join("lib/merchant_history_protection").to_s
        MerchantHistoryProtection.install(connection)
      end
    end
  end
end
