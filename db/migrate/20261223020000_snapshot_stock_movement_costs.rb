class SnapshotStockMovementCosts < ActiveRecord::Migration[8.1]
  def change
    add_column :stock_movements, :unit_cost, :decimal, precision: 10, scale: 2
    add_column :stock_movements, :cost_currency, :string
  end
end
