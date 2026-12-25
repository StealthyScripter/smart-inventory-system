require_relative "../../lib/clinic_history_protection"
class AddManualClinicBilling < ActiveRecord::Migration[8.1]
  def change
    create_table :clinic_services do |t|
      t.references :account, null: false, foreign_key: true
      t.string :identifier, null: false
      t.string :name, null: false
      t.string :category
      t.text :description
      t.string :billing_code
      t.decimal :price, precision: 14, scale: 2, null: false
      t.string :currency, null: false
      t.date :effective_date, null: false
      t.boolean :active, null: false, default: true
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end
    add_index :clinic_services, [:account_id, :identifier], unique: true
    create_table :patient_invoices do |t|
      t.references :account, null: false, foreign_key: true
      t.references :patient, null: false, foreign_key: true
      t.references :appointment, foreign_key: true
      t.references :consultation, foreign_key: true
      t.references :recorder, null: false, foreign_key: { to_table: :users }
      t.string :identifier, null: false
      t.string :currency, null: false
      t.date :invoice_date, null: false
      t.date :due_date, null: false
      t.string :status, null: false, default: "draft"
      t.decimal :discount, precision: 14, scale: 2, null: false, default: 0
      t.decimal :tax_rate, precision: 7, scale: 4, null: false, default: 0
      t.decimal :subtotal, precision: 14, scale: 2, null: false, default: 0
      t.decimal :tax_amount, precision: 14, scale: 2, null: false, default: 0
      t.decimal :total, precision: 14, scale: 2, null: false, default: 0
      t.text :patient_notes
      t.text :internal_notes
      t.datetime :issued_at
      t.datetime :voided_at
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end
    add_index :patient_invoices, :identifier, unique: true
    add_index :patient_invoices, [:id, :patient_id, :account_id], unique: true, name: "index_invoice_patient_owner"
    create_table :patient_invoice_lines do |t|
      t.references :patient_invoice, null: false, foreign_key: true
      t.references :clinic_service, foreign_key: true
      t.string :description, null: false
      t.decimal :quantity, precision: 12, scale: 4, null: false
      t.decimal :unit_price, precision: 14, scale: 4, null: false
      t.decimal :amount, precision: 14, scale: 2, null: false
      t.timestamps
    end
    create_table :patient_financial_entries do |t|
      t.references :account, null: false, foreign_key: true
      t.references :patient, null: false, foreign_key: true
      t.references :patient_invoice, null: false, foreign_key: true
      t.references :recorder, null: false, foreign_key: { to_table: :users }
      t.references :reversal_of, foreign_key: { to_table: :patient_financial_entries }
      t.string :entry_type, null: false
      t.decimal :amount, precision: 14, scale: 2, null: false
      t.string :currency, null: false
      t.date :entry_date, null: false
      t.string :payment_method
      t.string :reference
      t.string :submission_token, null: false
      t.text :reason, null: false
      t.text :internal_notes
      t.timestamps
    end
    add_index :patient_financial_entries, [:account_id, :submission_token], unique: true, name: "index_clinic_financial_retry"
    add_index :patient_financial_entries, :reversal_of_id, unique: true, where: "reversal_of_id IS NOT NULL", name: "index_clinic_single_reversal"
    add_foreign_key :patient_invoices, :patients, column: [:patient_id, :account_id], primary_key: [:id, :account_id], name: "fk_invoice_patient_owner"
    add_foreign_key :patient_financial_entries, :patient_invoices, column: [:patient_invoice_id, :patient_id, :account_id], primary_key: [:id, :patient_id, :account_id], name: "fk_financial_invoice_owner"
    add_check_constraint :patient_financial_entries, "amount > 0", name: "clinical_financial_amount_positive"
    add_check_constraint :patient_invoices, "discount >= 0 AND tax_rate >= 0 AND tax_rate <= 100 AND total >= 0", name: "clinical_invoice_nonnegative"
    reversible { |dir| dir.up { ClinicHistoryProtection.install(connection) } }
  end
end
