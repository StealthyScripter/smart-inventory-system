class CreateBasicSuiteModules < ActiveRecord::Migration[8.1]
  def change
    create_table :properties do |t|
      t.references :account, null: false, foreign_key: true
      t.string :name, null: false
      t.string :address
      t.timestamps
    end
    create_table :tenants do |t|
      t.references :account, null: false, foreign_key: true
      t.references :property, null: false, foreign_key: true
      t.string :name, null: false
      t.string :phone
      t.string :email
      t.boolean :active, null: false, default: true
      t.timestamps
    end
    create_table :rent_entries do |t|
      t.references :account, null: false, foreign_key: true
      t.references :tenant, null: false, foreign_key: true
      t.date :period, null: false
      t.decimal :amount_due, precision: 12, scale: 2, null: false
      t.decimal :amount_paid, precision: 12, scale: 2, null: false, default: 0
      t.timestamps
    end
    add_index :rent_entries, [:tenant_id, :period], unique: true
    add_check_constraint :rent_entries, "amount_due >= 0 AND amount_paid >= 0 AND amount_paid <= amount_due", name: "rent_valid_amounts"
    create_table :patients do |t|
      t.references :account, null: false, foreign_key: true
      t.string :name, null: false
      t.date :date_of_birth
      t.string :phone
      t.timestamps
    end
    create_table :appointments do |t|
      t.references :account, null: false, foreign_key: true
      t.references :patient, null: false, foreign_key: true
      t.datetime :starts_at, null: false
      t.string :practitioner, null: false
      t.string :status, null: false, default: "scheduled"
      t.timestamps
    end
    create_table :consultations do |t|
      t.references :account, null: false, foreign_key: true
      t.references :patient, null: false, foreign_key: true
      t.references :author, null: false, foreign_key: { to_table: :users }
      t.datetime :occurred_at, null: false
      t.text :notes, null: false
      t.timestamps
    end
  end
end
