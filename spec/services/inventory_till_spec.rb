require "rails_helper"
RSpec.describe "Inventory POS payments and tills" do
  let!(:actor) { User.create!(first_name: "Register", last_name: "Fixture", role: "supplier", email: "till@example.test", password: "password123") }
  let!(:account) { Account.create_with_owner!(creator: actor, name: "Register fixture", account_type: "enterprise_merchant", currency: "KES") }
  let!(:site) { Location.create!(account: account, name: "Register 1") }
  let!(:product) { Product.create!(account: account, category: Category.create!(name: "Till category"), name: "Till product", sku: "TILL-1", selling_price: 30, unit_cost: 1) }
  let!(:session) { InventoryTill.open!(account: account, actor: actor, location: site, opening_float: "100.00", token: SecureRandom.uuid) }
  before { StockPosting.new(product: product, actor: actor).entry!(location: site, kind: "receipt", quantity: 20, token: SecureRandom.uuid, reason: "Fictional stock") }
  def sale(**overrides)
    InventoryPosPosting.call(**{ account: account, actor: actor, location: site, session_id: session.id, token: SecureRandom.uuid,
      items: [{ product_id: product.id, quantity: 2 }], payment_method: "cash", tendered: "100.00" }.merge(overrides))
  end
  def close(**overrides)
    InventoryTill.close!(**{ account: account, actor: actor, session_id: session.id, token: SecureRandom.uuid,
      counted_cash: "160", cash_added: "0", cash_removed: "0", notes: "" }.merge(overrides))
  end
  it "posts one receipt, preserves change and rejects a changed payment retry" do
    token = SecureRandom.uuid
    receipt = sale(token: token)
    expect(sale(token: token)).to eq(receipt)
    payment = InventorySalePayment.sole
    expect([payment.amount, payment.tendered, payment.change_given]).to eq([60, 100, 40])
    expect(product.stock_levels.sole.current_quantity).to eq(18)
    expect { sale(token: token, tendered: "110") }.to raise_error(StockPosting::Invalid)
    expect(StoreSale.count).to eq(1)
  end
  it "counts only net physical cash and distinguishes shortages and overages" do
    sale
    sale(payment_method: "card", tendered: "60")
    sale(payment_method: "mobile_money", tendered: "60")
    count = close(counted_cash: "164", cash_added: "10", cash_removed: "5", notes: "Float adjustment")
    expect([count.net_cash_sales, count.expected_cash, count.variance, count.status]).to eq([60, 165, -1, "Shortage"])
    expect(session.reload.inventory_till_count).to eq(count)
    expect { sale }.to raise_error(StockPosting::Invalid)
  end
  it "records a balanced or overdrawn count accurately without treating an uncounted till as balanced" do
    expect(session.inventory_till_count).to be_nil
    sale
    expect(close.status).to eq("Balanced")
    next_session = InventoryTill.open!(account: account, actor: actor, location: site, opening_float: "100", token: SecureRandom.uuid)
    expect(close(session_id: next_session.id, counted_cash: "101").status).to eq("Overage")
  end
  it "makes closure retry idempotent and refuses a second count or mutation" do
    sale
    token = SecureRandom.uuid
    count = close(token: token)
    expect(close(token: token)).to eq(count)
    expect { close(token: token, counted_cash: "0") }.to raise_error(StockPosting::Invalid)
    expect { close }.to raise_error(StockPosting::Invalid)
    expect { count.update!(counted_cash: 0) }.to raise_error(ActiveRecord::ReadOnlyRecord)
    expect { InventoryTillCount.transaction(requires_new: true) { InventoryTillCount.where(id: count.id).delete_all } }.to raise_error(ActiveRecord::StatementInvalid)
  end
  it "rolls back insufficient cash and non-cash overpayment without posting stock" do
    expect { sale(tendered: "59") }.to raise_error(StockPosting::Invalid)
    expect { sale(payment_method: "card", tendered: "100") }.to raise_error(StockPosting::Invalid)
    expect { sale(tendered: "100.001") }.to raise_error(StockPosting::Invalid)
    expect(StoreSale.count).to eq(0)
    expect(product.stock_levels.sole.current_quantity).to eq(20)
  end
  it "does not infer historical tender or include an expense in the drawer" do
    StoreSalePosting.call(account: account, actor: actor, location: site, token: SecureRandom.uuid, items: [{ product_id: product.id, quantity: 1 }])
    expect(InventorySalePayment.count).to eq(0)
    expect(session.net_cash_sales).to eq(0)
    expect(close(counted_cash: "100").expected_cash).to eq(100)
  end
  it "rejects foreign registers, concurrent openings and another cashier's count" do
    expect { InventoryTill.open!(account: account, actor: actor, location: site, opening_float: "0", token: SecureRandom.uuid) }.to raise_error(StockPosting::Invalid)
    cashier = User.create!(first_name: "Other", last_name: "Cashier", role: "guest", email: "other-till@example.test", password: "password123")
    account.add_member!(cashier, role: "cashier")
    expect { close(actor: cashier) }.to raise_error(ActiveRecord::RecordNotFound)
    expect { sale(actor: cashier) }.to raise_error(ActiveRecord::RecordNotFound)
    other = Account.create!(name: "Foreign", account_type: "enterprise_merchant")
    foreign_site = Location.create!(account: other, name: "Foreign register")
    expect { InventoryTill.open!(account: account, actor: actor, location: foreign_site, opening_float: "0", token: SecureRandom.uuid) }.to raise_error(StockPosting::Invalid)
  end
  it "refuses to retrofit tender information onto a historical receipt" do
    token = SecureRandom.uuid
    receipt = StoreSalePosting.call(account: account, actor: actor, location: site, token: token, items: [{ product_id: product.id, quantity: 2 }])
    expect { sale(token: token) }.to raise_error(StockPosting::Invalid, /Historical/)
    expect(InventorySalePayment.count).to eq(0)
    expect(receipt.reload.total_amount).to eq(60)
  end
  it "refuses a destructive migration rollback with existing register history" do
    require Rails.root.join("db/migrate/20261230150000_create_inventory_tills").to_s
    expect do
      ActiveRecord::Migration.suppress_messages { CreateInventoryTills.new.migrate(:down) }
    end.to raise_error(ActiveRecord::IrreversibleMigration)
    expect(InventoryTillSession.find(session.id).opening_float).to eq(100)
  end
end
