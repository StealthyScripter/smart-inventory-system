require "rails_helper"

RSpec.describe "Merchant receipts and issues", type: :request do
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
