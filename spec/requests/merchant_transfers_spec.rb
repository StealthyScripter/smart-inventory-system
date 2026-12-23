require "rails_helper"

RSpec.describe "Merchant transfers", type: :request do
  let(:owner) { create_authenticated_user(role: "customer") }
  let(:account) { Account.create_with_owner!(creator: owner, name: "Parts", account_type: "enterprise_merchant") }
  let(:supplier) { Supplier.create!(name: "Parts", default_lead_time_days: 1) }
  let!(:source) { Location.create!(name: "Depot", account: account) }
  let!(:destination) { Location.create!(name: "Counter", account: account) }
  let(:product) do
    Product.create!(account: account, supplier: supplier, name: "Axle", sku: "AX", category: Category.create!(name: "Tools"))
  end
  let!(:level) { product.stock_levels.create!(account: account, location: source, current_quantity: 100, reserved_quantity: 5) }
  let(:payload) { { destination_id: destination.id, quantity: 20, token: SecureRandom.uuid, reason: "Replenish" } }
  let(:path) { "/merchant/inventory/#{level.id}/transfer" }

  before do
    MerchantProfile.create!(account: account, supplier: supplier, display_name: "Parts")
    login_as(owner)
  end

  it "posts both sides once and leaves reservations at the source" do
    get merchant_inventory_path
    expect(response.body).to include(path, "Counter")
    expect { 2.times { post path, params: payload } }.to change(StockMovement, :count).by(2)
    expect(response).to redirect_to(merchant_inventory_path)
    expect(level.reload.current_quantity).to eq(80)
    expect(level.reserved_quantity).to eq(5)
    expect(destination.stock_levels.sole.current_quantity).to eq(20)
    movements = StockMovement.order(:id)
    expect(movements.map(&:signed_quantity)).to eq([-20, 20])
    expect(movements.map(&:user_id).uniq).to eq([owner.id])
    expect(movements.map(&:account_id).uniq).to eq([account.id])
    expect(movements.first.source_location).to eq(source)
    expect(movements.last.destination_location).to eq(destination)
    post path, params: payload.merge(quantity: 30)
    expect(flash[:alert]).to be_present
    expect(level.reload.current_quantity).to eq(80)
  end

  describe "movement history" do
    let(:history) { "/merchant/inventory/#{level.id}/movements" }

    it "keeps original cost and currency on both legs and limits cost access" do
      product.update!(unit_cost: "12.50")
      post path, params: payload
      product.update!(unit_cost: "75.00")
      get history
      expect(response.body).to include("Unit cost USD 12.50", "Recorded by #{owner.full_name}")
      get "/merchant/inventory/#{destination.stock_levels.sole.id}/movements"
      expect(response.body).to include("Unit cost USD 12.50")
      viewer = create_authenticated_user(role: "customer")
      account.add_member!(viewer, role: "viewer")
      login_as(viewer)
      get history
      expect(response.body).to include("Replenish")
      expect(response.body).not_to include("Unit cost", "12.50", owner.email)
    end

    it "shows each site's signed change to a viewer" do
      post path, params: payload
      viewer = create_authenticated_user(role: "customer")
      account.add_member!(viewer, role: "viewer")
      login_as(viewer)
      get merchant_inventory_path
      expect(response.body).to include(history)
      get history
      expect(response.body).to include("Replenish", "-20", "100 → 80")
      expect(response.body).not_to include("+20")
      get "/merchant/inventory/#{destination.stock_levels.sole.id}/movements"
      expect(response.body).to include("+20", "0 → 20")
    end

    it "pages movements newest first even when timestamps match" do
      time = Time.current
      26.times do |index|
        product.stock_movements.create!(user: owner, account: account, movement_type: "adjustment",
          movement_date: time, quantity: 1, source_location: source, notes: "Entry #{index}.")
      end
      get history
      expect(response.body).to include("Entry 25.", "Older movements")
      expect(response.body).not_to include("Entry 0.")
      get history, params: { page: 2 }
      expect(response.body).to include("Entry 0.", "Newer movements")
      expect(response.body).not_to include("Entry 25.")
    end

    it "excludes foreign records and preserves unknown direction for old counts" do
      other = Account.create!(name: "Other", account_type: "enterprise_merchant")
      legacy = product.stock_movements.create!(user: owner, account: account, movement_type: "adjustment",
        movement_date: Time.current, quantity: 8, source_location: source, notes: "Old count")
      legacy.dup.update!(account: other, notes: "Foreign count")
      get history
      expect(response.body).to include("Old count", "8 units (direction unknown)")
      expect(response.body).not_to include("Foreign count")
      source.update_column(:account_id, other.id)
      get history
      expect(response).to have_http_status(:not_found)
    end
  end

  it "rejects invalid quantities, same-site transfers and missing tokens" do
    [{ quantity: 96 }, { quantity: 0 }, { quantity: "2.3" }, { destination_id: source.id }, { token: "" }].each do |bad|
      post path, params: payload.merge(bad)
      expect(flash[:alert]).to be_present
    end
    expect(level.reload.current_quantity).to eq(100)
    expect(StockMovement.count).to eq(0)
  end

  it "adds to existing stock without changing the destination reservation" do
    target = product.stock_levels.create!(location: destination, account: account, current_quantity: 6, reserved_quantity: 3)
    post path, params: payload
    expect(target.reload.current_quantity).to eq(26)
    expect(target.reserved_quantity).to eq(3)
    expect(level.reload.current_quantity).to eq(80)
    expect(StockMovement.sum(:balance_after) - StockMovement.sum(:balance_before)).to eq(0)
  end

  it "blocks foreign sites and read-only users" do
    other = Account.create!(name: "Other", account_type: "enterprise_merchant")
    foreign = Location.create!(name: "Elsewhere", account: other)
    post path, params: payload.merge(destination_id: foreign.id)
    expect(response).to have_http_status(:not_found)
    viewer = create_authenticated_user(role: "customer")
    account.add_member!(viewer, role: "viewer")
    login_as(viewer)
    get merchant_inventory_path
    expect(response.body).not_to include(path)
    post path, params: payload
    expect(response).to have_http_status(:forbidden)
    expect(level.reload.current_quantity).to eq(100)
    expect(StockMovement.count).to eq(0)
  end

  it "rolls back the first leg if the second movement fails" do
    allow(StockMovement).to receive(:create!).and_wrap_original do |method, **attributes|
      raise ActiveRecord::RecordInvalid if attributes[:destination_location]

      method.call(**attributes)
    end
    post path, params: payload
    expect(flash[:alert]).to be_present
    expect(level.reload.current_quantity).to eq(100)
    expect(destination.stock_levels).to be_empty
    expect(StockMovement.count).to eq(0)
  end
end
