class RestorePurchaseOrderReceipts < ActiveRecord::Migration[8.1]
  def change
    add_reference :purchase_orders, :account, foreign_key: true
    add_reference :purchase_orders, :received_location, foreign_key: { to_table: :locations }
    add_column :purchase_orders, :received_at, :datetime
    add_column :purchase_orders, :receipt_token, :string
    add_column :purchase_orders, :currency, :string
    reversible do |dir|
      dir.up do
        execute <<~SQL
          UPDATE purchase_orders SET account_id = (
            SELECT merchant_profiles.account_id FROM merchant_profiles WHERE merchant_profiles.supplier_id = purchase_orders.supplier_id
          )
        SQL
        execute <<~SQL
          UPDATE purchase_orders SET currency = COALESCE((SELECT accounts.currency FROM accounts WHERE accounts.id = purchase_orders.account_id), 'USD')
        SQL
      end
    end
    change_column_null :purchase_orders, :currency, false
  end
end
