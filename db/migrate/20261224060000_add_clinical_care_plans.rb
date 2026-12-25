require_relative "../../lib/clinic_history_protection"
class AddClinicalCarePlans < ActiveRecord::Migration[8.1]
  def change
    create_table :treatment_plans do |t|
      t.references :account, null: false, foreign_key: true
      t.references :patient, null: false, foreign_key: true
      t.references :consultation, foreign_key: true
      t.references :author, null: false, foreign_key: { to_table: :users }
      t.references :physician, null: false, foreign_key: { to_table: :users }
      t.string :title, null: false
      t.string :documented_condition
      t.text :description
      t.date :start_date, null: false
      t.date :review_date
      t.date :end_date
      t.string :status, null: false, default: "draft"
      t.text :clinical_notes
      t.text :patient_instructions
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end
    create_table :treatment_goals do |t|
      t.references :account, null: false, foreign_key: true
      t.references :patient, null: false, foreign_key: true
      t.references :treatment_plan, null: false, foreign_key: true
      t.references :baseline_observation, foreign_key: { to_table: :patient_observations }
      t.text :description, null: false
      t.string :measurement_type
      t.decimal :baseline_value, precision: 24, scale: 8
      t.decimal :target_value, precision: 24, scale: 8
      t.decimal :target_minimum, precision: 24, scale: 8
      t.decimal :target_maximum, precision: 24, scale: 8
      t.string :unit
      t.string :direction, null: false, default: "qualitative"
      t.date :start_date, null: false
      t.date :target_date
      t.string :status, null: false, default: "active"
      t.text :review_notes
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end
    create_table :medication_records do |t|
      t.references :account, null: false, foreign_key: true
      t.references :patient, null: false, foreign_key: true
      t.references :consultation, foreign_key: true
      t.references :treatment_plan, foreign_key: true
      t.references :prescriber, null: false, foreign_key: { to_table: :users }
      t.references :recorder, null: false, foreign_key: { to_table: :users }
      %i[name generic_name brand_name strength dose dose_unit route frequency formulation indication].each { |name| t.string name }
      t.date :start_date, null: false
      t.date :end_date
      t.date :refill_date
      t.decimal :quantity_supplied, precision: 16, scale: 4
      t.integer :days_supplied
      t.string :status, null: false, default: "active"
      t.text :patient_instructions
      t.text :notes
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end
    create_table :treatment_activities do |t|
      t.references :account, null: false, foreign_key: true
      t.references :patient, null: false, foreign_key: true
      t.references :treatment_plan, null: false, foreign_key: true
      t.references :medication_record, foreign_key: true
      t.references :appointment, foreign_key: true
      t.references :assignee, foreign_key: { to_table: :users }
      t.string :activity_type, null: false
      t.text :description, null: false
      t.date :due_date
      t.string :status, null: false, default: "pending"
      t.text :patient_instructions
      t.text :outcome_notes
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end
    create_table :clinical_revisions do |t|
      t.references :account, null: false, foreign_key: true
      t.references :patient, null: false, foreign_key: true
      t.references :record, polymorphic: true, null: false
      t.references :actor, null: false, foreign_key: { to_table: :users }
      t.integer :version, null: false
      t.text :snapshot, null: false
      t.text :reason, null: false
      t.timestamps
    end
    add_index :clinical_revisions, [:record_type, :record_id, :version], unique: true, name: "index_clinical_revision_version"
    create_table :treatment_feedbacks do |t|
      t.references :account, null: false, foreign_key: true
      t.references :patient, null: false, foreign_key: true
      t.references :treatment_plan, null: false, foreign_key: true
      t.references :author, null: false, foreign_key: { to_table: :users }
      t.text :body, null: false
      t.timestamps
    end
    add_column :clinical_releases, :record_version, :integer
    add_reference :patient_observations, :medication_record, foreign_key: true
    %i[treatment_plans treatment_goals medication_records treatment_activities treatment_feedbacks clinical_revisions].each do |table|
      add_foreign_key table, :patients, column: [:patient_id, :account_id], primary_key: [:id, :account_id], name: "fk_#{table}_patient_owner"
    end
    add_index :treatment_plans, [:id, :patient_id, :account_id], unique: true, name: "index_plan_patient_owner"
    %i[treatment_goals medication_records treatment_activities treatment_feedbacks].each do |table|
      add_foreign_key table, :treatment_plans, column: [:treatment_plan_id, :patient_id, :account_id], primary_key: [:id, :patient_id, :account_id], name: "fk_#{table}_plan_owner"
    end
    reversible do |dir|
      dir.up { ClinicHistoryProtection.install(connection) }
    end
  end
end
