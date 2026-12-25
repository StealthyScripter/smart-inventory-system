require "rails_helper"

RSpec.describe "Concurrent merchant order confirmations" do
  self.use_transactional_tests = false

  if ActiveRecord::Base.connection.adapter_name == "PostgreSQL"
    it "confirms only one competing order for the last units and preserves both price snapshots" do
      key = SecureRandom.hex(8)
      user = User.create!(first_name: "Fictional", last_name: "Concurrency", role: "customer",
        email: "#{key}@example.org", password: "password123")
      account = Account.create!(name: key, account_type: "enterprise_merchant")
      supplier = Supplier.create!(name: key)
      profile = MerchantProfile.create!(account: account, supplier: supplier, display_name: key)
      category = Category.create!(name: key)
      site = Location.create!(account: account, name: key)
      product = Product.create!(account: account, supplier: supplier, category: category, name: key, sku: key)
      level = product.stock_levels.create!(account: account, location: site, current_quantity: 2)
      orders = 2.times.map { Order.create!(user: user, total_amount: 20) }
      items = orders.map { |order| order.order_items.create!(product: product, supplier: supplier, account: account, quantity: 2, unit_price: 10, total_amount: 20) }
      barrier = Concurrent::CyclicBarrier.new(2)
      workers = items.map do |item|
        Thread.new do
          ActiveRecord::Base.connection_pool.with_connection do
            raise "Second connection unavailable" unless barrier.wait(10)
            FulfillmentService.new(OrderItem.find(item.id), actor: User.find(user.id)).transition_to!("processing")
            :confirmed
          rescue StockPosting::Invalid => error
            error.message
          end
        end
      end
      results = workers.map(&:value)
      expect(results.count(:confirmed)).to eq(1)
      expect(results.reject { |value| value == :confirmed }.sole).to match(/Insufficient/)
      expect(level.reload.current_quantity).to eq(0)
      expect(StockMovement.where(product: product).sum(:quantity)).to eq(2)
      expect(items.map { |item| item.reload.unit_price }).to eq([10, 10])
      expect(items.map(&:fulfillment_status)).to contain_exactly("processing", "pending")
    ensure
      workers&.each(&:join)
      StockMovement.where(product: product).delete_all if product
      orders&.each(&:destroy!)
      level&.destroy!
      product&.destroy!
      site&.destroy!
      category&.destroy!
      profile&.destroy!
      supplier&.destroy!
      account&.destroy!
      user&.destroy!
    end
  end
end
