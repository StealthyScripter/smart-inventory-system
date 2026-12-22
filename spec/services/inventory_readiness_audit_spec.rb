require "rails_helper"

RSpec.describe InventoryReadinessAudit do
  let(:merchant) { Account.create!(name: "First", account_type: "enterprise_merchant") }
  let(:other) { Account.create!(name: "Other", account_type: "enterprise_merchant") }
  let(:supplier) { Supplier.create!(name: "Shop", default_lead_time_days: 1) }
  let(:product) { Product.create!(name: "Item", sku: "TEST-AUDIT", category: Category.create!(name: "Goods"), supplier: supplier) }
  let!(:location) { Location.create!(name: "Shelf") }
  let!(:level) { product.stock_levels.create!(location: location, current_quantity: 8, reserved_quantity: 2) }

  it "distinguishes missing ownership from supplier-only ownership without backfilling records" do
    expect(described_class.call[:issues][:unowned_products]).to eq([product.id])
    MerchantProfile.create!(account: merchant, supplier: supplier, display_name: "First")

    report = described_class.call
    expect(report[:issues][:unowned_products]).to be_empty
    expect(report[:issues][:supplier_only_products]).to eq([product.id])
    expect(report[:issues][:unassigned_stock_levels]).to eq([level.id])
    expect(product.reload.account_id).to be_nil
    expect(level.reload.account_id).to be_nil
  end

  it "flags conflicting owners, incompatible location and over-reservation" do
    MerchantProfile.create!(account: merchant, supplier: supplier, display_name: "First")
    product.update!(account: other)
    location.update!(account: merchant)
    level.update!(account: merchant, reserved_quantity: 9)

    issues = described_class.call[:issues]
    expect(issues[:conflicting_products]).to eq([product.id])
    expect(issues[:conflicting_stock_levels]).to eq([level.id])
    expect(issues[:invalid_quantities]).to eq([level.id])
  end

  it "reports clean stock and preserves balances per product and location" do
    product.update!(account: merchant)
    location.update!(account: merchant)
    level.update!(account: merchant)
    report = described_class.call

    expect(report[:issues].values).to all(be_empty)
    expect(report[:balances]).to eq([[merchant.id, product.id, location.id, 8, 2]])
    expect(report[:counts][:stock_levels]).to eq(1)
  end
end
