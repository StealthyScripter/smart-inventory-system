class AddClinicalMeasurementSettings < ActiveRecord::Migration[8.1]
  def change
    create_table :clinical_measurement_settings do |t|
      t.references :account, null: false, foreign_key: true
      t.string :measurement_type, null: false
      t.string :display_name, null: false
      t.string :category, null: false
      t.string :preferred_unit, null: false
      t.decimal :lower_limit, precision: 24, scale: 8
      t.decimal :upper_limit, precision: 24, scale: 8
      t.string :reference_source
      t.string :reference_context
      t.boolean :available, null: false, default: true
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end
    add_index :clinical_measurement_settings, [:account_id, :measurement_type], unique: true, name: "practice_measurement_identity"
    add_check_constraint :clinical_measurement_settings, "(lower_limit IS NULL AND upper_limit IS NULL) OR (lower_limit IS NOT NULL AND upper_limit IS NOT NULL AND lower_limit <= upper_limit)", name: "practice_reference_order"
  end
end
