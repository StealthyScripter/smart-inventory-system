require "rails_helper"

RSpec.describe "Merchant physical counts", type: :request do
  let(:owner) { create_authenticated_user(role: "customer") }
  let(:account) { Account.create_with_owner!(creator: owner, name: "Parts", account_type: "enterprise_merchant") }
  let(:supplier) { Supplier.create!(name: "Parts", default_lead_time_days: 1) }
  let(:site) { Location.create!(name: "Depot", account: account) }
  let(:category) { Category.create!(name: "Tools") }
  let(:path) { "/merchant/stock_counts" }

  before do
    MerchantProfile.create!(account: account, supplier: supplier, display_name: "Parts")
    login_as(owner)
    site
    @levels = %w[Axle Bearing].map do |name|
      product = Product.create!(account: account, supplier: supplier, name: name, sku: name, category: category)
      product.stock_levels.create!(account: account, location: site, current_quantity: 100, reserved_quantity: 5)
    end
  end

  def start_count
    post path, params: { location_id: site.id }
    expect(response).to have_http_status(:see_other)
    @url = response.location
    follow_redirect!
    expect(response.body).to include("Axle", "Bearing")
    @ids = StockCount.last.lines.order(:id).ids
  end

  def submit(first = 95, second = 100, reason: "Damaged")
    patch @url, params: { reason: reason, observed: { @ids.first => first, @ids.last => second } }
  end

  it "saves the snapshot and posts only the discrepancy once" do
    get merchant_inventory_path
    expect(response.body).to include(path)
    start_count
    2.times { submit }
    count = StockCount.sole
    expect(count.status).to eq("posted")
    expect(count.user).to eq(owner)
    expect(count.posted_by).to eq(owner)
    expect(count.lines.order(:id).map(&:variance)).to eq([-5, 0])
    movement = StockMovement.sole
    expect(movement.signed_quantity).to eq(-5)
    expect(movement.notes).to include("Damaged")
    expect(count.lines.find(@ids.first).stock_movement).to eq(movement)
    expect(@levels.map { |level| level.reload.current_quantity }).to eq([95, 100])
    get @url
    expect(response.body).to include("Posted", "-5", "Damaged")
    get path
    expect(response.body).to include("Depot", "Posted")
  end

  it "rolls back all lines for a missing reason, invalid count or reserved units" do
    start_count
    submit(reason: " ")
    expect(flash[:alert]).to be_present
    [4, -1, "", "1.2"].each do |bad|
      submit(95, bad)
      expect(flash[:alert]).to be_present
    end
    expect(StockMovement.count).to eq(0)
    expect(@levels.first.reload.current_quantity).to eq(100)
    expect(StockCount.sole.status).to eq("open")
  end

  it "rejects changed stock even when the current balance returns to the snapshot" do
    start_count
    posting = StockPosting.new(product: @levels.last.product, actor: owner)
    [99, 100].each { |value| posting.adjust!(location: site, quantity: value, reason: "Recount") }
    expect { submit }.not_to change(StockMovement, :count)
    expect(flash[:alert]).to include("recount")
    expect(@levels.first.reload.current_quantity).to eq(100)
    patch "#{@url}/cancel"
    expect(StockCount.sole.status).to eq("cancelled")
    expect { submit }.not_to change(StockMovement, :count)
  end

  it "rejects foreign sites, foreign counts and unauthorized users" do
    start_count
    other = create_authenticated_user(role: "customer")
    shop = Account.create_with_owner!(creator: other, name: "Other", account_type: "enterprise_merchant")
    shop_supplier = Supplier.create!(name: "Other", default_lead_time_days: 1)
    MerchantProfile.create!(account: shop, supplier: shop_supplier, display_name: "Other")
    login_as(other)
    post path, params: { location_id: site.id }
    expect(response).to have_http_status(:not_found)
    get @url
    expect(response).to have_http_status(:not_found)
    submit
    expect(response).to have_http_status(:not_found)
    viewer = create_authenticated_user(role: "customer")
    account.add_member!(viewer, role: "viewer")
    login_as(viewer)
    submit
    expect(response).to have_http_status(:forbidden)
    patch "#{@url}/cancel"
    expect(response).to have_http_status(:forbidden)
    expect(StockMovement.count).to eq(0)
  end
end
