require "rails_helper"

RSpec.describe "Merchant receipts and issues", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:owner) { create_authenticated_user(role: "customer") }
  let(:account) { Account.create_with_owner!(creator: owner, name: "Parts", account_type: "enterprise_merchant") }
  let(:supplier) { Supplier.create!(name: "Parts", default_lead_time_days: 1) }
  let!(:depot) { Location.create!(name: "Depot", account: account) }
  let(:counter) { Location.create!(name: "Counter", account: account) }
  let(:product) do
    Product.create!(account: account, supplier: supplier, name: "Axle", sku: "AX", category: Category.create!(name: "Tools"))
  end
  let(:path) { "/merchant/inventory/entries" }
  let!(:receipt) do
    { product_id: product.id, location_id: depot.id, kind: "receipt", quantity: 100, token: SecureRandom.uuid, reason: "Delivery" }
  end

  before do
    MerchantProfile.create!(account: account, supplier: supplier, display_name: "Parts")
    login_as(owner)
  end

  it "receives into an empty site, transfers and issues once per submission" do
    get merchant_inventory_path
    expect(response.body).to include(path, "Receive stock")
    2.times { post path, params: receipt }
    level = depot.stock_levels.sole
    expect(level.current_quantity).to eq(100)
    post "/merchant/inventory/#{level.id}/transfer", params: { destination_id: counter.id, quantity: 20, token: SecureRandom.uuid }
    issue = receipt.merge(kind: "issue", quantity: 5, token: SecureRandom.uuid, reason: "Workshop")
    2.times { post path, params: issue }
    expect(level.reload.current_quantity).to eq(75)
    expect(counter.stock_levels.sole.current_quantity).to eq(20)
    expect(product.stock_movements.order(:id).map(&:signed_quantity)).to eq([100, -20, 20, -5])
    expect(product.stock_movements.order(:id).pluck(:movement_type)).to eq(%w[receipt transfer transfer issue])
  end

  it "rejects conflicts, overflows, invalid inputs and issues against reserved stock" do
    post path, params: receipt
    level = depot.stock_levels.sole
    level.update!(reserved_quantity: 98)
    [{ quantity: 99 }, { token: "" }, { kind: "sale" }, { quantity: "2.5" }, { quantity: 0 },
     { quantity: 2_147_483_647 }, { kind: "issue", quantity: 3 }].each_with_index do |change, index|
      post path, params: receipt.merge(token: index.zero? ? receipt[:token] : SecureRandom.uuid).merge(change)
      expect(flash[:alert]).to be_present
    end
    expect(level.reload.current_quantity).to eq(100)
    expect(product.stock_movements.count).to eq(1)
  end

  it "records two cartons of 24 as 48 base units and retains the pack size" do
    cartons = receipt.merge(quantity: 2, units_per_pack: 24)
    2.times { post path, params: cartons }
    level = depot.stock_levels.sole
    expect(level.current_quantity).to eq(48)
    expect(product.stock_movements.sole.units_per_pack).to eq(24)
    get "/merchant/inventory/#{level.id}/movements"
    expect(response.body).to include("2 packs × 24", "+48")
    post path, params: cartons.merge(quantity: 4, units_per_pack: 12)
    expect(flash[:alert]).to be_present
    post path, params: cartons.merge(kind: "issue", quantity: 1, token: SecureRandom.uuid)
    expect(level.reload.current_quantity).to eq(24)
  end

  describe "saved units" do
    let(:url) { "/merchant/products/#{product.id}/unit_conversions" }
    let(:carton) { { name: "Carton", base_unit: "Bottle", multiplier: "24", effective_on: Date.yesterday } }

    it "uses the effective conversion and retains historical units after a change" do
      post url, params: { unit_conversion: carton }
      expect(response).to redirect_to(edit_merchant_product_path(product))
      original = product.unit_conversions.sole
      get merchant_inventory_path
      expect(response.body).to include("Carton", "Bottle")
      entry = receipt.merge(quantity: 2, conversion_id: original.id)
      post path, params: entry
      level = depot.stock_levels.sole
      expect(level.current_quantity).to eq(48)
      post url, params: { unit_conversion: carton.merge(multiplier: 12, effective_on: Date.current) }
      post path, params: entry.merge(token: SecureRandom.uuid)
      expect(flash[:alert]).to be_present
      post path, params: entry.merge(token: SecureRandom.uuid, conversion_id: product.unit_conversions.order(:id).last.id)
      expect(level.reload.current_quantity).to eq(72)
      get merchant_inventory_movements_path(level)
      expect(response.body).to include("2 × Carton (24 Bottle)", "2 × Carton (12 Bottle)")
    end

    it "blocks inconsistent, future and foreign pack choices and unauthorized setup" do
      post url, params: { unit_conversion: carton.merge(multiplier: "1.5") }
      expect(response).to redirect_to(edit_merchant_product_path(product))
      expect(product.unit_conversions).to be_empty
      post url, params: { unit_conversion: carton.merge(effective_on: Date.tomorrow) }
      future = product.unit_conversions.sole
      post path, params: receipt.merge(conversion_id: future.id)
      expect(flash[:alert]).to be_present
      post url, params: { unit_conversion: carton.merge(base_unit: "Box") }
      expect(product.unit_conversions.count).to eq(1)
      other = Product.create!(name: "Other", sku: "OTHER", category: product.category, account: account, supplier: supplier)
      other_pack = other.unit_conversions.create!(carton)
      post path, params: receipt.merge(conversion_id: other_pack.id)
      expect(response).to have_http_status(:not_found)
      expect(product.stock_levels).to be_empty
      viewer = create_authenticated_user(role: "customer")
      account.add_member!(viewer, role: "viewer")
      login_as(viewer)
      post url, params: { unit_conversion: carton }
      expect(response).to have_http_status(:forbidden)
    end
  end

  it "refuses invalid pack sizes and multiplication overflow before writing" do
    ["", 0, -1, "1.5", 2_147_483_647].each do |size|
      post path, params: receipt.merge(units_per_pack: size, token: SecureRandom.uuid)
      expect(flash[:alert]).to be_present
    end
    expect(product.stock_levels).to be_empty
    expect(product.stock_movements).to be_empty
  end

  it "holds and releases available stock once while preserving existing reservations" do
    post path, params: receipt
    level = depot.stock_levels.sole
    level.update!(reserved_quantity: 2)
    holds = "/merchant/inventory/#{level.id}/reservations"
    get merchant_inventory_path
    expect(response.body).to include(holds)
    params = { quantity: 98, token: SecureRandom.uuid, reason: "Collection" }
    2.times { post holds, params: params }
    expect(level.reload.available_quantity).to eq(0)
    post holds, params: params.merge(token: SecureRandom.uuid)
    expect(flash[:alert]).to be_present
    hold = level.stock_reservations.sole
    get merchant_inventory_path
    expect(response.body).to include("Collection", "Release")
    2.times { patch "#{holds}/#{hold.id}/release" }
    expect(hold.reload.released_by).to eq(owner)
    expect(level.reload.reserved_quantity).to eq(2)
    expect(level.current_quantity).to eq(100)
    post holds, params: params
    expect(level.reload.reserved_quantity).to eq(2)
  end

  it "schedules an expiring hold and releases it once without changing physical stock" do
    post path, params: receipt
    level = depot.stock_levels.sole
    holds = "/merchant/inventory/#{level.id}/reservations"
    deadline = 2.hours.from_now.utc.change(sec: 0)
    data = { quantity: 25, token: SecureRandom.uuid, expires_at: deadline.strftime("%Y-%m-%dT%H:%M") }
    post holds, params: data
    hold = level.stock_reservations.sole
    expect(hold.expires_at).to eq(deadline)
    expect(ExpireStockReservationJob).to have_been_enqueued.with(hold.id).at(deadline)
    post holds, params: data.merge(expires_at: "")
    expect(flash[:alert]).to be_present
    ExpireStockReservationJob.perform_now(hold.id)
    expect(level.reload.available_quantity).to eq(75)
    get merchant_inventory_path
    expect(response.body).to include("Expires", "UTC")
    travel_to(deadline) do
      2.times { ExpireStockReservationJob.perform_now(hold.id) }
      expect(level.reload.available_quantity).to eq(100)
      expect(level.current_quantity).to eq(100)
      expect(hold.reload.release_reason).to eq("Expired")
      expect(hold.released_by).to be_nil
    end
  end

  it "rejects invalid deadlines and preserves the manual release reason on a late job" do
    post path, params: receipt
    level = depot.stock_levels.sole
    holds = "/merchant/inventory/#{level.id}/reservations"
    data = { quantity: 10, token: SecureRandom.uuid }
    ["yesterday", "2000-01-01T00:00", "2099-02-31T10:00"].each do |bad|
      post holds, params: data.merge(expires_at: bad)
      expect(flash[:alert]).to be_present
    end
    expect(level.reload.reserved_quantity).to eq(0)
    post holds, params: data.merge(expires_at: "2099-01-01T10:00")
    hold = level.stock_reservations.sole
    patch "#{holds}/#{hold.id}/release", params: { release_reason: "Customer cancelled" }
    ExpireStockReservationJob.perform_now(hold.id)
    expect(hold.reload.release_reason).to eq("Customer cancelled")
    expect(hold.released_by).to eq(owner)
    expect(level.reload.reserved_quantity).to eq(0)
    get merchant_inventory_movements_path(level)
    expect(response.body).to include("Released holds", "Customer cancelled")
    viewer = create_authenticated_user(role: "customer")
    account.add_member!(viewer, role: "viewer")
    login_as(viewer)
    get merchant_inventory_movements_path(level)
    expect(response.body).not_to include("Customer cancelled")
  end

  it "scopes reservations and releases to the level and adjustment permission" do
    post path, params: receipt
    level = depot.stock_levels.sole
    holds = "/merchant/inventory/#{level.id}/reservations"
    post holds, params: { quantity: 3, token: SecureRandom.uuid }
    hold = level.stock_reservations.sole
    patch "/merchant/inventory/#{counter.stock_levels.sole.id}/reservations/#{hold.id}/release"
    expect(response).to have_http_status(:not_found)
    viewer = create_authenticated_user(role: "customer")
    account.add_member!(viewer, role: "viewer")
    login_as(viewer)
    post holds, params: { quantity: 1, token: SecureRandom.uuid }
    expect(response).to have_http_status(:forbidden)
    patch "#{holds}/#{hold.id}/release"
    expect(response).to have_http_status(:forbidden)
    expect(level.reload.reserved_quantity).to eq(3)
  end

  it "flags low available stock on the dashboard until a hold is released" do
    post path, params: receipt
    level = depot.stock_levels.sole
    holds = "/merchant/inventory/#{level.id}/reservations"
    post holds, params: { quantity: 90, token: SecureRandom.uuid }
    get merchant_root_path
    expect(response.body).to include("No low stock items.")
    post holds, params: { quantity: 1, token: SecureRandom.uuid }
    get merchant_root_path
    row = Nokogiri::HTML(response.body).css("tbody tr").find { |entry| entry.text.include?(product.name) }
    expect(row.css("td").map(&:text)).to eq([product.name, "9", "10"])
    expect(level.reload.current_quantity).to eq(100)
    patch "#{holds}/#{level.stock_reservations.order(:id).last.id}/release"
    get merchant_root_path
    expect(response.body).to include("No low stock items.")
  end

  it "rejects undocumented issues and manual adjustments without mutating stock" do
    post path, params: receipt
    level = depot.stock_levels.sole
    post path, params: receipt.merge(kind: "issue", quantity: 5, token: SecureRandom.uuid, reason: " ")
    expect(flash[:alert]).to include("reason")
    patch merchant_inventory_item_path(level), params: { stock_level: { current_quantity: 95, reason: "" } }
    expect(flash[:alert]).to include("reason")
    expect(level.reload.current_quantity).to eq(100)
    expect(product.stock_movements.count).to eq(1)
  end

  it "blocks other shops and viewers" do
    foreign = Location.create!(name: "Other", account: Account.create!(name: "Other", account_type: "enterprise_merchant"))
    post path, params: receipt.merge(location_id: foreign.id)
    expect(response).to have_http_status(:not_found)
    viewer = create_authenticated_user(role: "customer")
    account.add_member!(viewer, role: "viewer")
    login_as(viewer)
    get merchant_inventory_path
    expect(response.body).not_to include(path)
    post path, params: receipt
    expect(response).to have_http_status(:forbidden)
    expect(product.stock_levels).to be_empty
    expect(product.stock_movements).to be_empty
  end
end
