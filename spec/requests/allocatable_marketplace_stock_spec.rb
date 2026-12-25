require "rails_helper"

RSpec.describe "Public allocatable stock", type: :request do
  let!(:account) { Account.create!(name: "Fictional allocation merchant", account_type: "enterprise_merchant") }
  let!(:supplier) { Supplier.create!(name: "Fictional allocation shop", default_lead_time_days: 1) }
  let!(:profile) { MerchantProfile.create!(account: account, supplier: supplier, display_name: supplier.name) }
  let!(:category) { Category.create!(name: "Fictional allocation category") }
  let!(:product) { Product.create!(account: account, supplier: supplier, category: category, name: "Fictional allocation item", sku: "UAT-ALLOCATABLE", selling_price: 5, marketplace_status: "public") }
  let!(:customer) { create_authenticated_user(role: "customer") }

  def level(name:, owner:, site_owner:, quantity:, reserved: 0)
    site = Location.create!(name: name, account: site_owner)
    product.stock_levels.find_or_initialize_by(location: site).tap do |row|
      row.update!(account: owner, current_quantity: quantity, reserved_quantity: reserved)
    end
  end

  it "does not advertise shared unowned stock or accept it at checkout and preserves every historical row" do
    row = level(name: "Fictional unassigned site", owner: account, site_owner: nil, quantity: 39)
    original = row.attributes
    get catalog_product_path(product)
    expect(response.body).to include("Out of stock")
    login_as(customer)
    post cart_path, params: { product_id: product.id, quantity: 2 }
    expect { post checkout_path }.not_to change(Order, :count)
    expect(row.reload.attributes).to eq(original)
    expect(StockMovement.count).to eq(0)
  end

  it "counts only positive available owned rows while retaining complete internal balances" do
    level(name: "Fictional owned site", owner: account, site_owner: account, quantity: 10, reserved: 3)
    level(name: "Fictional shared site", owner: account, site_owner: nil, quantity: 39)
    other = Account.create!(name: "Fictional other merchant", account_type: "enterprise_merchant")
    level(name: "Fictional unrelated site", owner: other, site_owner: other, quantity: 50)
    product.stock_levels.load
    expect(product.orderable_quantity?(8)).to be(false)
    expect(product.orderable_quantity?(7)).to be(true)
    expect(product.customer_availability).to eq("In stock")
    expect(product.available_stock).to eq(96)
    login_as(customer)
    post cart_path, params: { product_id: product.id, quantity: 7 }
    post checkout_path
    item = customer.orders.sole.order_items.sole
    FulfillmentService.new(item, actor: customer).transition_to!("processing")
    expect(product.stock_levels.sum(:current_quantity)).to eq(92)
    expect(product.stock_levels.sum(:reserved_quantity)).to eq(3)
    expect(product.reload.orderable_quantity?(1)).to be(false)
    expect(StockMovement.sole.signed_quantity).to eq(-7)
  end

  it "fails closed on missing or conflicting merchant ownership without assigning owners" do
    row = level(name: "Fictional owned site", owner: account, site_owner: account, quantity: 8)
    other = Account.create!(name: "Fictional conflicting merchant", account_type: "enterprise_merchant")
    product.update!(account: other)
    expect(product.orderable_quantity?(1)).to be(false)
    expect(row.reload.account).to eq(account)
    product.update!(account: nil)
    row.update!(account: nil)
    expect(product.orderable_quantity?(1)).to be(false)
    expect(row.reload.account_id).to be_nil
  end

  it "preserves explicitly labelled preorder and untracked pending-request behavior" do
    expect(product.customer_availability).to eq("Availability to be confirmed")
    expect(product.orderable_quantity?(2)).to be(true)
    level(name: "Fictional unassigned site", owner: account, site_owner: nil, quantity: 0)
    product.marketplace_listing.update!(availability: "preorder")
    expect(product.customer_availability).to eq("Preorder")
    expect(product.orderable_quantity?(2)).to be(true)
  end
end
