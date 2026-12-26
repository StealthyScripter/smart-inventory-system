require "rails_helper"
RSpec.describe StoreSalePosting do
  let!(:actor) { User.create!(first_name: "POS", last_name: "Fixture", role: "supplier", email: "pos@example.org", password: "password123") }
  let!(:account) { Account.create_with_owner!(creator: actor, name: "POS fixture", account_type: "enterprise_merchant") }
  let!(:location) { Location.create!(account: account, name: "POS site") }
  let!(:category) { Category.create!(name: "POS category") }
  let!(:products) { 2.times.map { |i| Product.create!(account: account, category: category, name: "POS #{i}", sku: "POS-#{i}", selling_price: 10 + i, unit_cost: 2) } }
  let(:token) { SecureRandom.uuid }
  let(:items) { products.map { |product| { product_id: product.id, quantity: 2 } } }
  before { products.each { |product| StockPosting.new(product: product, actor: actor).entry!(location: location, kind: "receipt", quantity: 5, token: SecureRandom.uuid, reason: "Fixture") } }
  def complete(**overrides)
    described_class.call(**{ account: account, actor: actor, location: location, token: token, items: items }.merge(overrides))
  end
  it "posts one immutable receipt with price snapshots and idempotent deductions" do
    sale = complete
    expect(sale.total_amount).to eq(42)
    expect(sale.sales_transactions.count).to eq(2)
    expect(products.map { |p| p.stock_levels.sole.current_quantity }).to eq([3, 3])
    expect(complete).to eq(sale)
    expect(StoreSale.count).to eq(1)
    expect(products.map { |p| p.stock_levels.sole.current_quantity }).to eq([3, 3])
    products.first.update!(selling_price: 99, name: "Changed")
    expect(sale.sales_transactions.first.product_name).to eq("POS 0")
    expect { sale.sales_transactions.first.update!(quantity: 99) }.to raise_error(ActiveRecord::ReadOnlyRecord)
    expect { sale.update!(total_amount: 1) }.to raise_error(ActiveRecord::ReadOnlyRecord)
    expect do
      StoreSale.transaction(requires_new: true) { StoreSale.where(id: sale.id).update_all(total_amount: 1) }
    end.to raise_error(ActiveRecord::StatementInvalid)
    expect do
      SalesTransaction.transaction(requires_new: true) { SalesTransaction.where(store_sale: sale).delete_all }
    end.to raise_error(ActiveRecord::StatementInvalid)
    expect { complete(items: [{ product_id: products.first.id, quantity: 1 }]) }.to raise_error(StockPosting::Invalid)
  end
  it "rolls back the entire sale if any product is unavailable" do
    expect { complete(items: [{ product_id: products.first.id, quantity: 2 }, { product_id: products.last.id, quantity: 6 }]) }.to raise_error(StockPosting::Invalid)
    expect(StoreSale.count).to eq(0)
    expect(SalesTransaction.count).to eq(0)
    expect(products.map { |p| p.stock_levels.sole.current_quantity }).to eq([5, 5])
  end
  it "rolls back earlier postings when a later stock posting fails" do
    allow_any_instance_of(StockPosting).to receive(:sell!).and_wrap_original do |original, **arguments|
      raise StockPosting::Invalid, "Failed posting" if arguments[:sale].sales_transactions.exists?
      original.call(**arguments)
    end
    expect { complete }.to raise_error(StockPosting::Invalid)
    expect(StoreSale.count).to eq(0)
    expect(products.map { |p| p.stock_levels.sole.current_quantity }).to eq([5, 5])
  end
end
