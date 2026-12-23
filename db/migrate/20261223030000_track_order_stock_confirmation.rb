class TrackOrderStockConfirmation < ActiveRecord::Migration[8.1]
  def change
    add_column :order_items, :stock_confirmed_at, :datetime
    add_column :order_items, :shipped_quantity, :integer, default: 0, null: false
    add_column :order_items, :cancelled_quantity, :integer, default: 0, null: false
    reversible do |dir|
      dir.up do
        execute "UPDATE order_items SET shipped_quantity = quantity WHERE fulfillment_status IN ('shipped', 'delivered')"
        execute "UPDATE order_items SET cancelled_quantity = quantity WHERE fulfillment_status = 'cancelled'"
      end
    end
  end
end
