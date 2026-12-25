require "rails_helper"
RSpec.describe "Concurrent manual billing" do
  self.use_transactional_tests = false
  if ActiveRecord::Base.connection.adapter_name == "PostgreSQL"
    it "serializes competing payments without over-allocation" do
      raise "Dedicated test database required" unless Rails.env.test? && ActiveRecord::Base.connection.current_database.end_with?("_test")
      key = SecureRandom.hex(8)
      actor = User.create!(first_name: "Fictional", last_name: "Billing", role: "guest", email: "#{key}@example.org", password: "Password123!")
      account = Account.create!(name: "Fictional concurrent clinic #{key}", account_type: "enterprise_merchant")
      ClinicMembership.create!(account: account, user: actor, roles: ["billing"])
      patient = Patient.create!(account: account, name: "Fictional concurrent patient #{key}")
      invoice = PatientInvoice.create!(account: account, patient: patient, recorder: actor, financial_actor: actor,
        currency: "USD", invoice_date: Date.current, due_date: Date.current)
      invoice.patient_invoice_lines.create!(description: "Fictional concurrent charge", quantity: 1, unit_price: 100)
      ClinicBilling.issue!(invoice, actor: actor, reason: "Verified concurrency fixture")
      barrier = Concurrent::CyclicBarrier.new(2)
      workers = 2.times.map do
        Thread.new do
          ActiveRecord::Base.connection_pool.with_connection do
            raise "Second connection unavailable" unless barrier.wait(10)
            ClinicBilling.post!(PatientInvoice.find(invoice.id), actor: User.find(actor.id), attributes: {
              entry_type: "payment", amount: 80, entry_date: Date.current, submission_token: SecureRandom.uuid, reason: "Fictional concurrent payment" })
            :recorded
          rescue ClinicBilling::Invalid => error
            error.message
          end
        end
      end
      expect(workers.map(&:value)).to contain_exactly(:recorded, "This entry exceeds the outstanding balance")
      expect(invoice.reload.balance).to eq(20)
      expect(PatientFinancialEntry.where(patient_invoice: invoice).count).to eq(1)
    ensure
      workers&.each(&:join)
      if account
        # Fixture cleanup only: transactional DDL on an explicitly isolated test DB.
        # Never expose an application endpoint for disabling historical protections.
        ActiveRecord::Base.transaction do
          connection = ActiveRecord::Base.connection
          tables = %w[patient_financial_entries patient_invoice_lines patient_invoices]
          tables.each { |table| connection.execute("ALTER TABLE #{table} DISABLE TRIGGER USER") }
          begin
            AuditLog.where(actor: actor).delete_all
            PatientFinancialEntry.where(account: account).delete_all
            PatientInvoiceLine.where(patient_invoice_id: PatientInvoice.where(account: account).select(:id)).delete_all
            PatientInvoice.where(account: account).delete_all
            ClinicMembership.where(account: account).delete_all
            Patient.where(account: account).delete_all
            account.destroy!
            actor.destroy!
          ensure
            tables.each { |table| connection.execute("ALTER TABLE #{table} ENABLE TRIGGER USER") }
          end
        end
      end
    end
  end
end
