class AddMerchantContactManagement < ActiveRecord::Migration[8.1]
  def change
    add_reference :suppliers, :owner_account, foreign_key: { to_table: :accounts }
    add_column :suppliers, :contact_person, :string
    add_column :suppliers, :supplied_categories, :text
    add_column :suppliers, :notes, :text
    add_column :suppliers, :contact_archived_at, :datetime
    add_column :suppliers, :lock_version, :integer, default: 0, null: false
    create_table :supplier_products do |t|
      t.references :account, null: false, foreign_key: true
      t.references :supplier, null: false, foreign_key: true
      t.references :product, null: false, foreign_key: true
      t.timestamps
    end
    add_index :supplier_products, [:supplier_id, :product_id], unique: true
    create_table :merchant_customers do |t|
      t.references :account, null: false, foreign_key: true
      t.references :platform_user, foreign_key: { to_table: :users }
      t.string :name, null: false
      t.string :phone
      t.string :email
      t.text :address
      t.text :notes
      t.datetime :archived_at
      t.integer :lock_version, default: 0, null: false
      t.timestamps
    end
    add_index :merchant_customers, [:account_id, :email], unique: true
  end
end
