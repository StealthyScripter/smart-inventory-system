class CreateStockCounts < ActiveRecord::Migration[8.1]
  def change
    create_table :stock_counts do |t|
      t.references :account, null: false, foreign_key: true
      t.references :location, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.references :posted_by, foreign_key: { to_table: :users }
      t.string :status, null: false, default: "open"
      t.text :reason
      t.datetime :posted_at
      t.timestamps
    end

    create_table :stock_count_lines do |t|
      t.references :stock_count, null: false, foreign_key: true
      t.references :stock_level, null: false, foreign_key: true
      t.references :stock_movement, foreign_key: true, index: { unique: true }
      t.datetime :level_updated_at, null: false
      t.integer :expected, null: false
      t.integer :observed
      t.index [:stock_count_id, :stock_level_id], unique: true
    end
  end
end
