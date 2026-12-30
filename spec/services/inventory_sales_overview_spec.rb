require "rails_helper"
RSpec.describe InventorySalesOverview do
  include ActiveSupport::Testing::TimeHelpers
  let!(:actor) { User.create!(first_name: "Period", last_name: "Fixture", role: "supplier", email: "period@example.test", password: "password123") }
  let!(:account) { Account.create_with_owner!(creator: actor, name: "Period business", account_type: "enterprise_merchant", currency: "KES") }
  let!(:site) { Location.create!(account: account, name: "Period register") }
  let!(:product) { Product.create!(account: account, category: Category.create!(name: "Period category"), name: "Period product", sku: "PERIOD-1", selling_price: 10, unit_cost: 1) }
  before { StockPosting.new(product: product, actor: actor).entry!(location: site, kind: "receipt", quantity: 30, token: SecureRandom.uuid, reason: "Fixture") }
  def legacy_sale(quantity)
    StoreSalePosting.call(account: account, actor: actor, location: site, token: SecureRandom.uuid, items: [{ product_id: product.id, quantity: quantity }])
  end
  it "uses local midnight, counts receipts instead of lines and leaves unknown methods unknown" do
    zone = described_class.zone
    travel_to(zone.local(2026, 12, 29, 23, 59)) { legacy_sale(2) }
    travel_to(zone.local(2026, 12, 30, 0, 1)) { legacy_sale(3) }
    summary = described_class.call(account: account, period: "day", now: zone.local(2026, 12, 30, 1))
    expect([summary[:total], summary[:receipt_count], summary[:unknown_payment], summary[:cash_sales]]).to eq([30, 1, 30, 0])
    expect(summary[:start].utc).to eq(Time.utc(2026, 12, 29, 21))
    expect(described_class.call(account: account, period: "week", now: zone.local(2026, 12, 30, 1))[:total]).to eq(50)
  end
  it "aggregates daily, weekly and monthly closed-count variances without treating floats as revenue" do
    zone = described_class.zone
    [[28, "99"], [29, "102"], [30, "100"]].each do |day, counted|
      travel_to(zone.local(2026, 12, day, 10)) do
        session = InventoryTill.open!(account: account, actor: actor, location: site, opening_float: "100", token: SecureRandom.uuid)
        InventoryTill.close!(account: account, actor: actor, session_id: session.id, token: SecureRandom.uuid, counted_cash: counted, cash_added: "0", cash_removed: "0", notes: "Fixture")
      end
    end
    day = described_class.call(account: account, period: "day", now: zone.local(2026, 12, 30, 11))
    week = described_class.call(account: account, period: "week", now: zone.local(2026, 12, 30, 11))
    month = described_class.call(account: account, period: "month", now: zone.local(2026, 12, 30, 11))
    expect([day[:closed_sessions], day[:variance], day[:total]]).to eq([1, 0, 0])
    expect([week[:closed_sessions], week[:variance], month[:variance]]).to eq([3, 1, 1])
    other = Account.create!(name: "Other period business", account_type: "enterprise_merchant")
    expect(described_class.call(account: other, period: "month", now: zone.local(2026, 12, 30, 11))[:closed_sessions]).to eq(0)
  end
  it "includes completed legacy standalone sales once and never invents their tender method" do
    zone = described_class.zone
    now = zone.local(2026, 12, 30, 10)
    travel_to(now) do
      StockPosting.new(product: product, actor: actor).sell!(location: site, quantity: 2, token: SecureRandom.uuid, customer: "Legacy fictional sale")
      legacy_sale(3)
    end
    summary = described_class.call(account: account, period: "day", now: now)
    expect([summary[:total], summary[:receipt_count], summary[:unknown_payment], summary[:cash_sales]]).to eq([50, 2, 50, 0])
    expect(summary[:trend].sum(&:last)).to eq(50)
    other = Account.create!(name: "Unrelated legacy business", account_type: "enterprise_merchant")
    expect(described_class.call(account: other, period: "day", now: now)[:total]).to eq(0)
  end
end
