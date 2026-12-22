class AddStockMovementBalances < ActiveRecord::Migration[8.1]
  def change
    # Historical adjustments did not always preserve direction. Leave them unknown.
    add_column :stock_movements, :balance_before, :integer
    add_column :stock_movements, :balance_after, :integer
    add_column :stock_movements, :operation_key, :string
    add_index :stock_movements, :operation_key, unique: true
  end
end
