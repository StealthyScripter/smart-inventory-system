require "rails_helper"
RSpec.describe "Merchant business concurrency" do
  self.use_transactional_tests = false
  if ActiveRecord::Base.connection.adapter_name == "PostgreSQL"
    before do
      key = SecureRandom.hex(8)
      @actor = User.create!(first_name: "Fictional", last_name: "Concurrent", role: "supplier", email: "#{key}@example.org", password: "password123")
      @account = Account.create_with_owner!(creator: @actor, name: key, account_type: "enterprise_merchant")
      @supplier = Supplier.create!(name: key)
      MerchantProfile.create!(account: @account, supplier: @supplier, display_name: key)
      @site = Location.create!(account: @account, name: key)
      @category = Category.create!(name: key)
      @product = Product.create!(account: @account, supplier: @supplier, category: @category, name: key, sku: key, selling_price: 2, unit_cost: 1)
      @product.stock_levels.create!(account: @account, location: @site, current_quantity: 5)
    end

    def race(&operation)
      barrier = Concurrent::CyclicBarrier.new(2)
      threads = 2.times.map do
        Thread.new do
          ActiveRecord::Base.connection_pool.with_connection do
            raise "Connection barrier failed" unless barrier.wait(10)
            operation.call
          rescue StockPosting::Invalid
            :rejected
          end
        end
      end
      threads.map(&:value)
    ensure
      threads&.each(&:join)
    end

    it "deducts a retried multi-product sale once across concurrent connections" do
      token = SecureRandom.uuid
      results = race do
        StoreSalePosting.call(account: Account.find(@account.id), actor: @actor, location: @site, token: token,
          items: [{ product_id: @product.id, quantity: 5 }]).id
      end
      expect(results.uniq.size).to eq(1)
      expect(StoreSale.where(account: @account).count).to eq(1)
      expect(@product.stock_levels.sole.current_quantity).to eq(0)
      expect(StockMovement.where(product: @product, movement_type: "sale").count).to eq(1)
    end

    it "rejects a competing receipt beyond the remaining ordered quantity" do
      @order = PurchaseOrder.create!(account: @account, supplier: @supplier, user: @actor,
        purchase_order_items_attributes: [{ product_id: @product.id, quantity: 5, unit_cost: 1 }])
      @order.update!(status: "ordered")
      quantities = { @order.purchase_order_items.sole.id.to_s => "4" }
      results = race { PurchaseOrderReceiving.call(PurchaseOrder.find(@order.id), location: @site, actor: @actor, quantities: quantities, token: SecureRandom.uuid) }
      expect(results).to contain_exactly(:partially_received, :rejected)
      expect(@product.stock_levels.sole.current_quantity).to eq(9)
      expect(@order.purchase_receipts.count).to eq(1)
    end

    after do
      # Only isolated fixture identities are removed; temporarily suspend history guards
      # inside this cleanup transaction, then reinstall before releasing table locks.
      connection = ActiveRecord::Base.connection
      connection.transaction do
        tables = %w[purchase_receipt_lines purchase_receipts store_sales sales_transactions]
        tables.each { |table| connection.execute("ALTER TABLE #{table} DISABLE TRIGGER USER") }
        sales = StoreSale.where(account: @account)
        orders = PurchaseOrder.where(account: @account)
        receipts = PurchaseReceipt.where(account: @account)
        PurchaseReceiptLine.where(purchase_receipt_id: receipts.select(:id)).delete_all
        receipts.delete_all
        SalesTransaction.where(product: @product).delete_all
        AuditLog.where(auditable_type: "StoreSale", auditable_id: sales.select(:id)).delete_all
        AuditLog.where(auditable_type: "PurchaseOrder", auditable_id: orders.select(:id)).delete_all
        sales.delete_all
        PurchaseOrderItem.where(purchase_order_id: orders.select(:id)).delete_all
        orders.delete_all
        StockMovement.where(product: @product).delete_all
        StockLevel.where(product: @product).delete_all
        @product.destroy!
        @site.destroy!
        @category.destroy!
        MerchantProfile.where(account: @account).delete_all
        @supplier.destroy!
        @account.destroy!
        @actor.destroy!
        tables.each { |table| connection.execute("ALTER TABLE #{table} ENABLE TRIGGER USER") }
      end
    end
  end
end
