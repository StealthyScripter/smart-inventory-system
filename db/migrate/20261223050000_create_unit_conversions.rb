class CreateUnitConversions < ActiveRecord::Migration[8.1]
  def change
    create_table :unit_conversions do |t|
      t.references :product, null: false, foreign_key: true
      t.string :name, null: false
      t.string :base_unit, null: false
      t.integer :multiplier, null: false
      t.date :effective_on, null: false
      t.timestamps
      t.index [:product_id, :name, :effective_on], unique: true
    end
    add_reference :stock_movements, :unit_conversion, foreign_key: true
  end
end
