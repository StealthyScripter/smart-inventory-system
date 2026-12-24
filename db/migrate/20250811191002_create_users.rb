class CreateUsers < ActiveRecord::Migration[7.0]
  def change
    create_table :users do |t|
      t.string :email, null: false
      t.string :first_name, null: false
      t.string :last_name, null: false
      t.string :role, null: false
      t.references :location, null: true, foreign_key: true

      t.timestamps
    end

    add_index :users, :email, unique: true
    # Locations and users reference one another. Add this side only after users exists.
    add_foreign_key :locations, :users, column: :manager_id unless foreign_key_exists?(:locations, :users, column: :manager_id)
  end
end
