require "rails_helper"

RSpec.describe "UX navigation", type: :request do
  let!(:category) { Category.create!(name: "UX Category") }
  let!(:supplier) { Supplier.create!(name: "UX Supplier", default_lead_time_days: 7) }
  let!(:merchant_user) { create_authenticated_user(role: "supplier", email: "ux.merchant@example.com") }
  let!(:customer_user) { create_authenticated_user(role: "customer", email: "ux.customer@example.com") }
  let!(:merchant_account_owner) { create_authenticated_user(role: "customer", email: "ux.account.owner@example.com") }

  before do
    SupplierUser.create!(supplier: supplier, user: merchant_user)
  end

  def body_doc
    Nokogiri::HTML(response.body)
  end

  it "renders approved merchant sidebar navigation and persistent POS shortcut" do
    login_as(merchant_user)

    get merchant_root_path

    expect(response).to have_http_status(:success)
    expect(body_doc.css(".merchant-primary-nav a").map { |link| link.css("span").last.text }).to eq(%w[Dashboard MyStore Transactions Contacts Analytics Messages Profile])
    expect(body_doc.at_css(".account-bottom-nav")).to be_nil
    expect(body_doc.at_css(".merchant-topbar")).to be_present
  end

  it "renders customer navigation with home and cart actions" do
    login_as(customer_user)

    get catalog_path

    expect(response).to have_http_status(:success)
    expect(body_doc.css(".pubnav a").map(&:text)).to eq(["Marketplace", "Categories", "Stores", "My orders", "Messages", "Profile"])
    expect(body_doc.css(".account-bottom-nav")).to be_empty
    expect(body_doc.at_css(".pubheader").text).to include("Cart")
    expect(response.body).to include("theme-customer")
  end

  it "renders a customer profile hub with prominent orders and bookings" do
    login_as(customer_user)

    get customer_profile_path

    expect(response).to have_http_status(:success)
    profile = body_doc.at_css(".customer-profile")
    expect(profile.text).to include(customer_user.full_name, customer_user.email, "Personal information", "Your account", "My orders", "Messages", "Notifications", "Service bookings", "Help and FAQ", "Sign out")
    expect(profile.css("a").map { |link| link["href"] }).to include(customer_orders_path, edit_customer_profile_path, customer_service_bookings_path)
    expect(body_doc.css(".pubnav a").map(&:text)).to include("Profile")
    expect(profile.text).not_to include("My lists", "Contact us")
  end

  it "renders a merchant profile hub with role-specific actions" do
    account = Account.create_with_owner!(creator: merchant_account_owner, name: "Merchant Account", account_type: "enterprise_merchant")
    supplier_record = Supplier.create!(name: "Merchant Co", default_lead_time_days: 7)
    MerchantProfile.create!(account: account, supplier: supplier_record, display_name: "Merchant Co")
    login_as(merchant_account_owner)

    get merchant_profile_path, params: { tab: "business" }

    expect(response).to have_http_status(:success)
    expect(response.body).not_to include(">Orders<")
    expect(response.body).not_to include(">Bookings<")
    expect(response.body).to include("Team")
    expect(response.body).to include("Locations")
    expect(response.body).to include("Edit business")
    expect(response.body).to include("Settings")
    expect(response.body).to include("theme-enterprise-merchant")
    expect(response.body).to include("merchant-profile-hub")
    expect(response.body).not_to include("Enterprise Merchant Account")
  end

  it "serves root as the public marketplace landing page for guests" do
    get root_path

    expect(response).to have_http_status(:success)
    expect(body_doc.css(".pubheader").size).to eq(1)
    expect(body_doc.css(".pubnav a").map(&:text)).to eq(["Marketplace", "Categories", "Stores"])
    expect(body_doc.css(".hero").size).to eq(1)
    expect(response.body).to include("Find what you need, all in one place.", "Explore stores")
    expect(response.body).not_to include("Marketplace / Catalog", "topbar topbar--account")
  end

  it "renders catalog pagination controls when enough rows exist" do
    25.times do |index|
      Product.create!(
        name: "UX Product #{index}",
        sku: "UX-PRODUCT-#{index}",
        category: category,
        supplier: supplier,
        marketplace_status: "public"
      )
    end

    get catalog_path

    expect(response).to have_http_status(:success)
    expect(response.body).to include("Page 1")
    expect(response.body).to include("Next")
    expect(response.body).not_to include("Marketplace / Catalog")
  end
end
