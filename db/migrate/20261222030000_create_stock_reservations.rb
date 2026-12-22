class CreateStockReservations < ActiveRecord::Migration[8.1]
  def change
    create_table :stock_reservations do |t|
      t.references :account, null: false, foreign_key: true
      t.references :stock_level, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.references :released_by, foreign_key: { to_table: :users }
      t.datetime :released_at
      t.integer :quantity, null: false
      t.string :token, null: false
      t.text :reason
      t.timestamps
      t.index [:stock_level_id, :user_id, :token], unique: true
      t.check_constraint "quantity > 0", name: "positive_reserved_units"
    end
  end
end
