class AddPackSizeToStockMovements < ActiveRecord::Migration[8.1]
  def change
    add_column :stock_movements, :units_per_pack, :integer
  end
end
