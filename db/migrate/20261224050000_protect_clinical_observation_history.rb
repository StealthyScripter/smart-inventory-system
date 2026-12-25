require_relative "../../lib/clinic_history_protection"

class ProtectClinicalObservationHistory < ActiveRecord::Migration[8.1]
  def up
    add_column :patient_observations, :original_value, :string
    add_column :patient_observations, :original_unit, :string
    add_column :patient_observations, :normalized_value, :string
    add_column :patient_observations, :normalized_unit, :string
    add_column :patient_observations, :normalization_method, :string
    add_column :patient_observations, :patient_reported, :boolean, null: false, default: false
    add_column :patient_observations, :reference_interval, :string
    add_column :patient_observations, :collection_context, :text
    add_column :patient_observations, :specimen_type, :string
    add_column :patient_observations, :device_method, :string
    add_reference :patient_observations, :consultation, foreign_key: true
    add_reference :patient_observations, :appointment, foreign_key: true
    execute "UPDATE patient_observations SET original_value=value, original_unit=unit, normalized_value=value, normalized_unit=unit, normalization_method='legacy_recorded_v1'"
    change_column_null :patient_observations, :original_value, false
    change_column_null :patient_observations, :original_unit, false
    add_index :patients, [:id, :account_id], unique: true
    add_index :appointments, [:id, :patient_id, :account_id], unique: true, name: "index_appointment_patient_owner"
    add_index :consultations, [:id, :patient_id, :account_id], unique: true, name: "index_encounter_patient_owner"
    add_index :patient_observations, [:id, :patient_id, :account_id], unique: true, name: "index_observation_patient_owner"
    %i[patient_observations consultations patient_accesses patient_intakes appointments].each do |table|
      add_foreign_key table, :patients, column: [:patient_id, :account_id], primary_key: [:id, :account_id], name: "fk_#{table}_patient_owner"
    end
    add_foreign_key :patient_observations, :patient_observations, column: [:previous_id, :patient_id, :account_id], primary_key: [:id, :patient_id, :account_id], name: "fk_observation_correction_owner"
    add_foreign_key :consultations, :consultations, column: [:previous_id, :patient_id, :account_id], primary_key: [:id, :patient_id, :account_id], name: "fk_encounter_correction_owner"
    add_foreign_key :patient_observations, :consultations, column: [:consultation_id, :patient_id, :account_id], primary_key: [:id, :patient_id, :account_id], name: "fk_observation_encounter_owner"
    %i[patient_observations consultations patient_intakes].each do |table|
      add_foreign_key table, :appointments, column: [:appointment_id, :patient_id, :account_id], primary_key: [:id, :patient_id, :account_id], name: "fk_#{table}_appointment_owner"
    end
    %i[patient_observations consultations].each do |table|
      add_check_constraint table, "previous_id IS NULL OR previous_id < id", name: "#{table}_acyclic_history"
    end
    add_check_constraint :patient_observations, "original_value = value AND original_unit = unit", name: "observation_original_preserved"
    create_table :observation_reviews do |t|
      t.references :account, null: false, foreign_key: true
      t.references :patient, null: false, foreign_key: true
      t.references :patient_observation, null: false, foreign_key: true
      t.references :reviewer, null: false, foreign_key: { to_table: :users }
      t.string :status, null: false
      t.text :notes
      t.timestamps
    end
    add_foreign_key :observation_reviews, :patient_observations, column: [:patient_observation_id, :patient_id, :account_id], primary_key: [:id, :patient_id, :account_id], name: "fk_review_observation_owner"
    create_table :clinical_releases do |t|
      t.references :account, null: false, foreign_key: true
      t.references :patient, null: false, foreign_key: true
      t.references :record, polymorphic: true, null: false
      t.references :actor, null: false, foreign_key: { to_table: :users }
      t.string :decision, null: false
      t.text :reason
      t.timestamps
    end
    add_foreign_key :clinical_releases, :patients, column: [:patient_id, :account_id], primary_key: [:id, :account_id], name: "fk_clinical_release_patient_owner"
    ClinicHistoryProtection.install(connection)
  end

  def down
    raise ActiveRecord::IrreversibleMigration, "Historical protection must not be removed while retaining clinical records"
  end
end
