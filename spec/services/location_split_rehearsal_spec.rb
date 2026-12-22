require "rails_helper"

RSpec.describe LocationSplitRehearsal do
  let!(:site) { Location.create!(name: "Warehouse") }
  let(:actor) { User.create!(first_name: "Site", last_name: "Operator", role: "admin", email: "site@example.org", password: "password123") }
  let(:category) { Category.create!(name: "Goods") }
  let!(:levels) do
    %w[Alpha Beta].map do |name|
      account = Account.create!(name: name, account_type: "enterprise_merchant")
      product = Product.create!(account: account, category: category, sku: name, name: name)
      StockLevel.create!(account: account, product: product, location: site, current_quantity: 7, reserved_quantity: 2)
    end
  end

  it "moves balances and history to distinct merchant sites without generating extra levels" do
    movement = StockMovement.create!(account: levels.first.account, product: levels.first.product, user: actor,
      quantity: 3, movement_date: Time.current, movement_type: "sale", source_location: site)
    expect { described_class.call }.to change(Location, :count).by(2).and change(StockLevel, :count).by(0)
    expect(levels.map { |level| level.reload.location_id }.uniq.size).to eq(2)
    levels.each do |level|
      expect(level.location.account_id).to eq(level.account_id)
      expect([level.current_quantity, level.reserved_quantity]).to eq([7, 2])
    end
    expect(movement.reload.source_location_id).to eq(levels.first.location_id)
    expect(site.reload.stock_levels).to be_empty
    expect { described_class.call }.not_to change(Location, :count)
  end

  it "rolls back the entire split when ownership is unclear" do
    StockMovement.create!(product: levels.first.product, user: actor, quantity: 1,
      movement_type: "sale", source_location: site, movement_date: Time.current)
    expect { described_class.call }.to raise_error(LocationSplitRehearsal::UnresolvedOwnership)
    expect(Location.count).to eq(1)
    expect(levels.first.reload.location).to eq(site)
  end
end
