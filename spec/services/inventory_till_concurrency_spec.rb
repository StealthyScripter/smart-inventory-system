require "rails_helper"
RSpec.describe "Inventory register concurrency" do
  self.use_transactional_tests = false
  if ActiveRecord::Base.connection.adapter_name == "PostgreSQL"
    before do
      key = SecureRandom.hex(10)
      @actor = User.create!(first_name: "Till", last_name: "Concurrent", role: "guest", email: "#{key}@example.test", password: "password123")
      @account = Account.create_with_owner!(creator: @actor, name: key, account_type: "enterprise_merchant")
      @supplier = Supplier.create!(name: key)
      MerchantProfile.create!(account: @account, supplier: @supplier, display_name: key)
      @site = Location.create!(account: @account, name: key)
      @category = Category.create!(name: key)
      @product = Product.create!(account: @account, supplier: @supplier, category: @category, name: key, sku: key, selling_price: 10)
      @product.stock_levels.create!(account: @account, location: @site, current_quantity: 20)
    end
    def race(&block)
      barrier = Concurrent::CyclicBarrier.new(2)
      2.times.map do |index|
        Thread.new do
          ActiveRecord::Base.connection_pool.with_connection do
            raise "Barrier timeout" unless barrier.wait(10)
            block.call(index)
          rescue StockPosting::Invalid
            :rejected
          end
        end
      end.map(&:value)
    end
    def open_till(token = SecureRandom.uuid)
      InventoryTill.open!(account: Account.find(@account.id), actor: @actor, location: @site, opening_float: "100", token: token)
    end
    def paid_sale(session, token)
      InventoryPosPosting.call(account: Account.find(@account.id), actor: @actor, location: @site, session_id: session.id,
        token: token, items: [{ product_id: @product.id, quantity: 2 }], payment_method: "cash", tendered: "25")
    end
    def close_till(session, token)
      InventoryTill.close!(account: Account.find(@account.id), actor: @actor, session_id: session.id,
        token: token, counted_cash: "120", cash_added: "0", cash_removed: "0", notes: "Fixture")
    end
    it "posts one paid receipt across duplicate concurrent submissions" do
      session = open_till
      token = SecureRandom.uuid
      expect(race { paid_sale(session, token).id }.uniq.size).to eq(1)
      expect(InventorySalePayment.where(account: @account).count).to eq(1)
      expect(@product.stock_levels.sole.current_quantity).to eq(18)
    end
    it "records a closure once across concurrent retries" do
      session = open_till
      paid_sale(session, SecureRandom.uuid)
      token = SecureRandom.uuid
      expect(race { close_till(session, token).id }.uniq.size).to eq(1)
      expect(InventoryTillCount.where(account: @account).sole.variance).to eq(0)
    end
    it "allows only one simultaneous opening for a register" do
      results = race { open_till }
      expect(results.count(:rejected)).to eq(1)
      expect(InventoryTillSession.open_sessions.where(account: @account, location: @site).count).to eq(1)
    end
    it "serializes sale completion against closing so no completed cash sale is omitted" do
      session = open_till
      race { |i| i.zero? ? paid_sale(session, SecureRandom.uuid) : close_till(session, SecureRandom.uuid) }
      count = InventoryTillCount.where(account: @account).sole
      expect(count.net_cash_sales).to eq(InventorySalePayment.where(account: @account, inventory_till_session: session).sum(:amount))
      expect(count.expected_cash).to eq(100 + count.net_cash_sales)
      expect { paid_sale(session, SecureRandom.uuid) }.to raise_error(StockPosting::Invalid)
    end
    after do
      # Existing suite convention: isolated fixture cleanup only, never review data.
      # History guards are restored in the same transaction before locks are released.
      connection = ActiveRecord::Base.connection
      connection.transaction do
        history = %w[inventory_sale_payments inventory_till_counts inventory_till_sessions sales_transactions store_sales]
        history.each { |table| connection.execute("ALTER TABLE #{table} DISABLE TRIGGER USER") }
        AuditLog.where(actor_id: @actor.id).delete_all
        %w[inventory_sale_payments inventory_till_counts inventory_till_sessions].each do |table|
          connection.execute("DELETE FROM #{table} WHERE account_id = #{Integer(@account.id)}")
        end
        SalesTransaction.where(user_id: @actor.id).delete_all
        %w[store_sales stock_movements stock_levels products locations merchant_profiles account_memberships].each do |table|
          connection.execute("DELETE FROM #{table} WHERE account_id = #{Integer(@account.id)}")
        end
        Account.where(id: @account.id).delete_all
        Supplier.where(id: @supplier.id).delete_all
        Category.where(id: @category.id).delete_all
        User.where(id: @actor.id).delete_all
        history.each { |table| connection.execute("ALTER TABLE #{table} ENABLE TRIGGER USER") }
      end
    end
  end
end
