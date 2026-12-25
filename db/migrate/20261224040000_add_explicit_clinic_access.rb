class AddExplicitClinicAccess < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :patient_session_version, :integer, null: false, default: 0
    create_table :clinic_memberships do |t|
      t.references :account, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.json :roles, null: false, default: []
      t.boolean :active, null: false, default: true
      t.datetime :invited_at
      t.datetime :activated_at
      t.timestamps
    end
    add_index :clinic_memberships, [:account_id, :user_id], unique: true
    create_table :patient_accesses do |t|
      t.references :account, null: false, foreign_key: true
      t.references :patient, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.boolean :active, null: false, default: false
      t.datetime :invited_at
      t.datetime :activated_at
      t.timestamps
    end
    add_index :patient_accesses, [:account_id, :user_id], unique: true, where: "active = TRUE", name: "index_active_patient_account_identity"
    add_index :patient_accesses, :patient_id, unique: true, where: "active = TRUE", name: "index_active_patient_identity"
    create_table :patient_intakes do |t|
      t.references :account, null: false, foreign_key: true
      t.references :patient, null: false, foreign_key: true
      t.references :appointment, null: false, foreign_key: true
      t.references :recorder, null: false, foreign_key: { to_table: :users }
      t.string :intake_type, null: false
      t.text :chief_complaint, null: false
      t.text :symptoms
      t.text :arrival_notes
      t.datetime :recorded_at, null: false
      t.timestamps
    end
    add_reference :appointments, :physician, foreign_key: { to_table: :users }
    add_reference :appointments, :requested_by, foreign_key: { to_table: :users }
    add_reference :appointments, :follow_up_of, foreign_key: { to_table: :appointments }
    add_column :appointments, :checked_in_at, :datetime
    add_column :appointments, :ready_at, :datetime
    add_reference :consultations, :appointment, foreign_key: true
    add_reference :consultations, :previous, foreign_key: { to_table: :consultations }, index: { unique: true }
    add_column :consultations, :status, :string, null: false, default: "completed"
    add_column :consultations, :started_at, :datetime
    add_column :consultations, :completed_at, :datetime
    add_column :consultations, :subjective, :text
    add_column :consultations, :objective, :text
    add_column :consultations, :assessment, :text
    add_column :consultations, :plan_notes, :text
    add_column :consultations, :correction_reason, :text
    add_column :patients, :active, :boolean, null: false, default: true
    add_column :patients, :normalized_name, :string
    add_column :patients, :normalized_phone, :string
    add_index :patients, [:account_id, :normalized_name, :date_of_birth], name: "index_clinic_patient_duplicate_names"
    add_index :patients, [:account_id, :normalized_phone], name: "index_clinic_patient_duplicate_phones"
    reversible do |direction|
      direction.up do
        # Only grandfather memberships that already had care access in a demonstrable clinic.
        evidence = "am.account_id IN (SELECT DISTINCT account_id FROM patients)"
        execute <<~SQL
          INSERT INTO clinic_memberships (account_id,user_id,roles,active,activated_at,created_at,updated_at)
          SELECT am.account_id,am.user_id,'["administrator","physician"]',TRUE,CURRENT_TIMESTAMP,CURRENT_TIMESTAMP,CURRENT_TIMESTAMP
          FROM account_memberships am
          WHERE am.active = TRUE AND am.role IN ('owner','admin','manager') AND #{evidence}
        SQL
        patient_class = Class.new(ActiveRecord::Base) { self.table_name = "patients" }
        patient_class.find_each do |patient|
          patient.update_columns(normalized_name: patient.name.to_s.unicode_normalize(:nfkc).downcase.gsub(/[[:punct:]]/, "").squish,
            normalized_phone: patient.phone.to_s.gsub(/\D/, "").presence)
        end
      end
    end
  end
end
