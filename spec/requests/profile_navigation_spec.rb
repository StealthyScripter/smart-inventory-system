require "rails_helper"
RSpec.describe "Approved Inventory profile navigation", type: :request do
  let!(:supplier) { Supplier.create!(name: "Profile supplier") }
  def doc
    Nokogiri::HTML(response.body)
  end
  def merchant(account_type: "enterprise_merchant", role: "owner")
    user = create_authenticated_user(role: "supplier")
    account = Account.create!(name: "Profile account", account_type: account_type)
    account.add_member!(user, role: role)
    MerchantProfile.create!(account: account, supplier: supplier, display_name: "Profile business")
    login_as(user)
    [user, account]
  end
  it "redirects guests away from customer profile" do
    get customer_profile_path
    expect(response).to redirect_to(login_path)
  end
  it "shows the customer's own information and only implemented account links" do
    customer = create_authenticated_user(role: "customer")
    login_as(customer)
    get customer_profile_path
    expect(response).to have_http_status(:ok)
    profile = doc.at_css(".customer-profile")
    expect(profile.text).to include(customer.full_name, customer.email, "Personal information", "Your account")
    expect(profile.css("a").map { |a| a["href"] }).to include(edit_customer_profile_path, customer_orders_path, customer_conversations_path, notifications_path, customer_service_bookings_path, customer_analytics_path, inventory_help_path)
    expect(profile.text).not_to include("My lists", "Contact us", "Internal ID")
    expect(profile.css("form[action='/logout'] input[name='_method'][value='delete']")).not_to be_empty
    expect(doc.css(".account-bottom-nav")).to be_empty
  end
  it "blocks merchants from the customer profile" do
    merchant
    get customer_profile_path
    expect(response).to have_http_status(:forbidden)
  end
  it "preserves individual merchant location access without enterprise team or settings" do
    user, = merchant(account_type: "individual_merchant")
    get merchant_profile_path, params: { tab: "business" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Profile business", edit_merchant_shop_path(supplier), locations_path)
    links = doc.css(".tabs a").map { |a| a["href"] }
    expect(links).to include(locations_path, inventory_help_path)
    expect(links).not_to include(merchant_members_path, edit_merchant_account_settings_path)
  end
  it "keeps existing catalog and services accessible without duplicate marketplace search" do
    merchant(account_type: "individual_merchant")
    get merchant_catalog_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Products", "Services")
    expect(doc.css(".merchant-primary-nav").size).to eq(1)
    expect(response.body).not_to include("Marketplace / Catalog", 'placeholder="Search marketplace"')
  end
  it "preserves authorized team, location and account-setting links" do
    merchant
    get merchant_profile_path
    expect(response).to have_http_status(:ok)
    links = doc.css(".tabs a").map { |a| a["href"] }
    expect(links).to eq([merchant_profile_path, merchant_profile_path(tab: "business"), merchant_members_path, locations_path, edit_merchant_account_settings_path, inventory_help_path])
    expect(doc.css(".merchant-primary-nav a span").map(&:text)).to include("Profile", "Analytics")
  end
  it "limits the employee profile to personal identification and help without financial or team links" do
    user, = merchant(role: "employee")
    get merchant_profile_path
    expect(response).to have_http_status(:ok)
    expect(doc.at_css(".merchant-profile-hub").text).to include(user.full_name, user.email)
    expect(doc.css(".tabs a").map { |a| a["href"] }).to eq([merchant_profile_path, inventory_help_path])
    expect(doc.css(".side-nav a").map { |a| a["href"] }).not_to include(merchant_analytics_path, merchant_contacts_path, merchant_members_path)
    get merchant_members_path
    expect(response).to have_http_status(:forbidden)
  end
  it "keeps exactly three dashboard metrics and moves enterprise actions to Profile" do
    merchant
    get merchant_root_path
    expect(response).to have_http_status(:ok)
    expect(doc.css(".merchant-kpis section").size).to eq(3)
    expect(doc.css(".merchant-kpis h2").map(&:text)).to eq(["Listings", "Pending orders", "Today's transactions"])
    expect(doc.at_css(".main h1").text).to eq("Dashboard")
    expect(doc.css(".main a").map { |a| a["href"] }).not_to include(merchant_members_path, edit_merchant_account_settings_path)
  end
  it "uses the approved marketplace header once and excludes redundant breadcrumbs" do
    login_as(create_authenticated_user(role: "customer"))
    get catalog_path
    expect(response).to have_http_status(:ok)
    expect(doc.css(".pubheader").size).to eq(1)
    expect(response.body.scan('placeholder="Search marketplace"').size).to eq(1)
    expect(response.body).not_to include("Marketplace / Catalog", "Marketplace / Search")
  end
  it "uses seven business navigation entries and the shared customer shopping header" do
    merchant
    get merchant_profile_path
    expect(doc.css(".merchant-primary-nav a").map { |a| a.css("span").last.text }).to eq(["Dashboard", "MyStore", "Transactions", "Contacts", "Analytics", "Messages", "Profile"])
    expect(doc.css(".side-nav svg").size).to eq(7)
    login_as(create_authenticated_user(role: "customer"))
    get customer_profile_path
    expect(doc.css(".pubnav a").map(&:text)).to eq(["Marketplace", "Categories", "Stores", "My orders", "Messages", "Profile"])
    expect(doc.css(".sidebar,.account-bottom-nav")).to be_empty
  end
end
