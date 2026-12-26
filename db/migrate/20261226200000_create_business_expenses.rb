class CreateBusinessExpenses < ActiveRecord::Migration[8.0]
  def change
    create_table :business_expenses do |t|
      t.references :account, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.references :supplier, foreign_key: true
      t.string :reference, null: false
      t.string :submission_token, null: false
      t.date :expense_date, null: false
      t.string :description, null: false
      t.string :category, null: false
      t.decimal :amount, precision: 14, scale: 2, null: false
      t.string :currency, null: false
      t.string :payee
      t.text :notes
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end
    add_index :business_expenses, [:account_id, :submission_token], unique: true
    add_index :business_expenses, :reference, unique: true
    add_check_constraint :business_expenses, "amount > 0 AND amount < 100000000", name: "business_expense_amount_valid"
    create_table :business_expense_revisions do |t|
      t.references :business_expense, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.integer :version, null: false
      t.text :snapshot, null: false
      t.text :reason, null: false
      t.timestamps
    end
    add_index :business_expense_revisions, [:business_expense_id, :version], unique: true, name: "expense_revision_version"
    reversible do |direction|
      direction.up do
        require Rails.root.join("lib/merchant_history_protection").to_s
        MerchantHistoryProtection.install(connection)
      end
    end
  end
end
