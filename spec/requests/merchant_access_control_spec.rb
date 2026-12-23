require "rails_helper"

RSpec.describe "Merchant account access control", type: :request do
  let!(:category) { Category.create!(name: "Access Control Category") }
  let!(:supplier) { Supplier.create!(name: "Access Control Merchant", default_lead_time_days: 7) }
  let!(:location) { Location.create!(name: "Access Control Warehouse") }
  let!(:product) do
    Product.create!(
      name: "Access Control Product",
      sku: "ACCESS-CONTROL",
      category: category,
      supplier: supplier,
      marketplace_status: "draft"
    )
  end
  let!(:stock_level) { product.stock_levels.create!(location: location, current_quantity: 3, reserved_quantity: 0) }

  def account_backed_user(role:, status: "active", email: "#{role}.access@example.com")
    user = create_authenticated_user(role: "customer", email: email)
    account = Account.create!(name: "#{role} Merchant", account_type: "enterprise_merchant", status: status)
    account.account_memberships.create!(user: user, role: role)
    MerchantProfile.create!(account: account, supplier: supplier, display_name: "#{role} Merchant")
    user
  end

  it "keeps a viewer's inventory read-only and rejects direct publication and withdrawal" do
    login_as(account_backed_user(role: "viewer"))
    get merchant_inventory_path
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("stock_level[current_quantity]", "List on marketplace", "Keep private/local")

    %w[marketplace local].each do |choice|
      patch merchant_inventory_product_marketplace_path(product), params: { visibility_choice: choice }
      expect(response).to have_http_status(:forbidden)
      expect(product.reload.marketplace_status).to eq("draft")
      expect(product.marketplace_listing).to be_nil
    end
  end

  it "does not grant publication to stock operators" do
    login_as(account_backed_user(role: "inventory_manager"))
    patch merchant_inventory_product_marketplace_path(product), params: { visibility_choice: "marketplace" }
    expect(response).to have_http_status(:forbidden)
    expect(product.reload.marketplace_status).to eq("draft")
  end

  it "changes both visibility records for an owner and rejects malformed choices" do
    login_as(account_backed_user(role: "owner"))
    path = merchant_inventory_product_marketplace_path(product)
    patch path, params: { visibility_choice: "marketplace" }
    expect(product.reload).to be_publicly_listed
    patch path, params: { visibility_choice: "typo" }
    expect(response).to have_http_status(:unprocessable_content)
    expect(product.reload).to be_publicly_listed
    patch path, params: { visibility_choice: "local" }
    expect(product.reload.listing_scope).to eq("local")
    expect(product.marketplace_listing).not_to be_visible
  end

  it "rolls back product visibility when its listing cannot be saved" do
    login_as(account_backed_user(role: "owner"))
    product.update!(listing_scope: "both", marketplace_status: "public")
    product.marketplace_listing.update_column(:availability, "invalid")
    patch merchant_inventory_product_marketplace_path(product), params: { visibility_choice: "local" }
    expect(flash[:alert]).to be_present
    expect(product.reload).to be_publicly_listed
  end

  it "allows catalog managers to manage catalog but not account settings" do
    user = account_backed_user(role: "catalog_manager")
    login_as(user)

    get merchant_products_path
    expect(response).to have_http_status(:success)

    get edit_merchant_shop_path(supplier)
    expect(response).to have_http_status(:forbidden)
  end

  it "allows inventory managers to view and adjust inventory but not catalog publishing tools" do
    user = account_backed_user(role: "inventory_manager")
    login_as(user)

    get merchant_inventory_path
    expect(response).to have_http_status(:success)

    patch merchant_inventory_item_path(stock_level), params: { stock_level: { current_quantity: 7, reason: "Recount" } }
    expect(response).to redirect_to(merchant_inventory_path)
    expect(stock_level.reload.current_quantity).to eq(7)
    movement = StockMovement.sole
    expect(movement.signed_quantity).to eq(4)
    expect(movement.account).to eq(user.merchant_accounts.sole)
    expect(movement.destination_location).to eq(location)
    patch merchant_inventory_item_path(stock_level), params: { stock_level: { expected_quantity: 3, current_quantity: 9 } }
    expect(flash[:alert]).to include("refresh")
    expect(stock_level.reload.current_quantity).to eq(7)

    get merchant_products_path
    expect(response).to have_http_status(:forbidden)
  end

  it "allows order managers into orders but not inventory settings" do
    customer = create_authenticated_user(role: "customer", email: "order.manager.customer@example.com")
    order = Order.create!(user: customer, status: "confirmed", total_amount: 10)
    order.order_items.create!(product: product, supplier: supplier, quantity: 1, unit_price: 10, total_amount: 10)
    user = account_backed_user(role: "order_manager")
    login_as(user)

    get merchant_orders_path
    expect(response).to have_http_status(:success)

    get merchant_inventory_path
    expect(response).to have_http_status(:forbidden)
  end

  it "allows service managers into services and bookings" do
    user = account_backed_user(role: "service_manager")
    login_as(user)

    get merchant_services_path
    expect(response).to have_http_status(:success)

    get merchant_service_bookings_path
    expect(response).to have_http_status(:success)
  end

  it "blocks employees from admin-only shop settings" do
    user = account_backed_user(role: "employee")
    login_as(user)

    get edit_merchant_shop_path(supplier)

    expect(response).to have_http_status(:forbidden)
  end

  it "blocks suspended merchant accounts from marketplace management" do
    user = account_backed_user(role: "owner", status: "suspended")
    login_as(user)

    get merchant_products_path

    expect(response).to have_http_status(:forbidden)
  end

  it "blocks customers without merchant account membership from merchant areas" do
    user = create_authenticated_user(role: "customer", email: "plain.customer@example.com")
    login_as(user)

    get merchant_products_path

    expect(response).to have_http_status(:forbidden)
  end
end
