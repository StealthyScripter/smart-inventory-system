require "rails_helper"
RSpec.describe "Concurrent property manual receipt recording" do
  self.use_transactional_tests = false
  if ActiveRecord::Base.connection.adapter_name == "PostgreSQL"
    it "allows only one competing receipt when both would overpay the charge" do
      raise "Dedicated test database required" unless Rails.env.test? && ActiveRecord::Base.connection.current_database.end_with?("_test")
      key = SecureRandom.hex(8)
      user = User.create!(first_name: "Fictional", last_name: "Manager", email: "#{key}@example.org", password: "FictionalProperty123!", role: "guest")
      account = Account.create!(name: "Fictional concurrent property #{key}", account_type: "enterprise_merchant")
      PropertyMembership.create!(account: account, user: user)
      property = Property.create!(account: account, name: "Fictional concurrent house")
      tenant = Tenant.create!(account: account, property: property, name: "Fictional concurrent tenant")
      charge = RentEntry.create!(account: account, tenant: tenant, period: Date.current, amount_due: 100)
      barrier = Concurrent::CyclicBarrier.new(2)
      workers = 2.times.map do
        Thread.new do
          ActiveRecord::Base.connection_pool.with_connection do
            raise "Second connection unavailable" unless barrier.wait(10)
            PropertyPayments.receipt!(RentEntry.find(charge.id), actor: User.find(user.id), attributes: { amount: "80", received_on: Date.current, submission_token: SecureRandom.uuid, reason: "Fictional concurrent receipt" })
            :recorded
          rescue PropertyPayments::Invalid => error
            error.message
          end
        end
      end
      expect(workers.map(&:value)).to contain_exactly(:recorded, "Receipt exceeds the outstanding amount")
      expect(charge.reload.amount_paid).to eq(80)
      expect(charge.balance).to eq(20)
      expect(PropertyPaymentEvent.where(rent_entry: charge).count).to eq(1)
    ensure
      workers&.each(&:join)
      if account
        ActiveRecord::Base.transaction do
          connection = ActiveRecord::Base.connection
          connection.execute "ALTER TABLE property_payment_events DISABLE TRIGGER USER"
          connection.execute "ALTER TABLE property_units DISABLE TRIGGER USER"
          begin
            AuditLog.where(actor: user).delete_all
            PropertyPaymentEvent.where(account: account).delete_all
            RentEntry.where(account: account).delete_all
            Tenant.where(account: account).delete_all
            PropertyUnit.where(account: account).delete_all
            Property.where(account: account).delete_all
            PropertyMembership.where(account: account).delete_all
            account.destroy!
            user.destroy!
          ensure
            connection.execute "ALTER TABLE property_units ENABLE TRIGGER USER"
            connection.execute "ALTER TABLE property_payment_events ENABLE TRIGGER USER"
          end
        end
      end
    end
  end
end
