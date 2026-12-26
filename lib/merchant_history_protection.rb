module MerchantHistoryProtection
  TABLES = %w[store_sales sales_transactions business_expense_revisions purchase_receipts purchase_receipt_lines].freeze
  def self.install(connection)
    if connection.adapter_name == "PostgreSQL"
      connection.execute <<~SQL
        CREATE OR REPLACE FUNCTION merchant_reject_history_change() RETURNS trigger LANGUAGE plpgsql AS $$
        BEGIN RAISE EXCEPTION 'Merchant history is immutable'; RETURN OLD; END; $$
      SQL
    end
    TABLES.select { |table| connection.table_exists?(table) }.each do |table|
      %w[UPDATE DELETE].each do |operation|
        name = "protect_#{table}_#{operation.downcase}"
        if connection.adapter_name == "PostgreSQL"
          connection.execute "DROP TRIGGER IF EXISTS #{name} ON #{table}"
          connection.execute "CREATE TRIGGER #{name} BEFORE #{operation} ON #{table} FOR EACH ROW EXECUTE FUNCTION merchant_reject_history_change()"
        else
          connection.execute "DROP TRIGGER IF EXISTS #{name}"
          connection.execute "CREATE TRIGGER #{name} BEFORE #{operation} ON #{table} BEGIN SELECT RAISE(ABORT, 'Merchant history is immutable'); END"
        end
      end
    end
  end
end
