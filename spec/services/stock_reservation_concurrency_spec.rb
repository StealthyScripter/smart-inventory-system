require "rails_helper"

RSpec.describe "Concurrent stock reservations" do
  self.use_transactional_tests = false

  if ActiveRecord::Base.connection.adapter_name == "PostgreSQL"
    it "allows only one of two simultaneous claims for the last five units" do
      key = SecureRandom.hex(8)
      user = User.create!(first_name: "Stock", last_name: "Test", role: "customer",
        email: "#{key}@example.com", password: "password123")
      account = Account.create!(name: key, account_type: "enterprise_merchant")
      category = Category.create!(name: key)
      site = Location.create!(account: account, name: key)
      product = Product.create!(account: account, category: category, name: key, sku: key)
      level = product.stock_levels.create!(account: account, location: site, current_quantity: 5)
      barrier = Concurrent::CyclicBarrier.new(2)
      workers = 2.times.map do
        Thread.new do
          ActiveRecord::Base.connection_pool.with_connection do
            posting = StockPosting.new(product: Product.find(product.id), actor: User.find(user.id))
            stock = StockLevel.find(level.id)
            raise "Second connection unavailable" unless barrier.wait(10)

            posting.reserve!(level: stock, quantity: 5, token: SecureRandom.uuid, reason: "Last five")
            :reserved
          rescue StockPosting::Invalid => error
            error.message
          end
        end
      end
      expect(workers.map(&:value)).to contain_exactly(:reserved, "Insufficient available units.")
      expect(level.reload.available_quantity).to eq(0)
      expect(level.stock_reservations.sole.quantity).to eq(5)
    ensure
      workers&.each(&:join)
      StockReservation.where(stock_level: level).delete_all if level
      level&.destroy!
      product&.destroy!
      site&.destroy!
      category&.destroy!
      account&.destroy!
      user&.destroy!
    end
  end
end
