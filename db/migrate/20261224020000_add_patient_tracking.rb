class AddPatientTracking < ActiveRecord::Migration[8.1]
  def change
    add_column :patients, :identifier, :string
    reversible do |dir|
      dir.up { execute "UPDATE patients SET identifier = 'PAT-' || id" }
    end
    change_column_null :patients, :identifier, false
    add_index :patients, :identifier, unique: true
    create_table :patient_observations do |t|
      t.references :account, null: false, foreign_key: true
      t.references :patient, null: false, foreign_key: true
      t.references :recorder, null: false, foreign_key: { to_table: :users }
      t.references :previous, foreign_key: { to_table: :patient_observations }, index: { unique: true }
      t.string :measurement_type, null: false
      t.string :value, null: false
      t.string :unit, null: false
      t.datetime :observed_at, null: false
      t.string :source, null: false
      t.text :notes
      t.text :correction_reason
      t.timestamps
    end
    add_index :patient_observations, [:patient_id, :measurement_type, :observed_at], name: 'index_patient_measurement_history'
  end
end
