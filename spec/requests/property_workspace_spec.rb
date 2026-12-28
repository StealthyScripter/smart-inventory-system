require "rails_helper"

RSpec.describe "Contextual Property Manager workspace", type: :request do
  let!(:account) { Account.create!(name: "Fictional workspace", account_type: "enterprise_merchant", currency: "KES") }
  let!(:manager) { create_authenticated_user(role: "guest") }
  let!(:grant) { PropertyMembership.create!(account: account, user: manager) }
  let!(:property) { Property.create!(account: account, name: "Fictional Maple", address: "100 Example Street", unit_number: "A1", occupancy_status: "occupied") }
  let!(:tenant) { Tenant.create!(account: account, property: property, name: "Fictional Resident", phone: "555-0101") }
  let!(:other_account) { Account.create!(name: "Other organization", account_type: "enterprise_merchant") }
  let!(:other_property) { Property.create!(account: other_account, name: "Restricted property") }
  let!(:request) { MaintenanceRequest.create!(account: account, property: property, tenant: tenant, reporter: manager, title: "Fictional leaking tap", description: "Kitchen tap drips", reported_on: Date.current, contact_channel: "phone") }

  before do
    post "/property/sign_in", params: { email: manager.email, password: "password123" }
  end

  it "opens Properties with scoped cards, search and only two primary navigation links" do
    get property_root_path
    expect(response).to redirect_to(property_projects_path)
    follow_redirect!
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Fictional Maple", "Occupied", "New maintenance requests")
    expect(response.body).not_to include("Restricted property")
    nav = Nokogiri::HTML(response.body).at_css(".property-primary-nav")
    expect(nav.css("a").map(&:text)).to eq(["Properties", "Profile"])
    get property_projects_path, params: { q: "no match" }
    expect(response.body).not_to include("Fictional Maple")
    get property_profile_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(manager.email, "Team and permissions")
  end

  it "renders all authorized property and unit tabs without duplicating records" do
    counts = [Property.count, Tenant.count, MaintenanceRequest.count, RentEntry.count]
    %w[profile units maintenance payments].each do |section|
      get property_project_path(property, section: section)
      expect(response).to have_http_status(:ok), "Property #{section}: #{response.body[0, 300]}"
      expect(response.body).to include("Fictional Maple")
    end
    %w[tenants condition lease payments maintenance].each do |section|
      get property_unit_workspace_path(property, section: section)
      expect(response).to have_http_status(:ok), "Unit #{section}: #{response.body[0, 300]}"
      expect(response.body).to include("A1")
    end
    expect([Property.count, Tenant.count, MaintenanceRequest.count, RentEntry.count]).to eq(counts)
    get property_unit_workspace_path(property)
    expect(response.body).to include("Fictional Resident", "555-0101")
    get property_project_path(property, section: "invented")
    expect(response).to have_http_status(:not_found)
  end

  it "shows the same maintenance identity at property and unit level, with status and text filters" do
    [property_project_path(property, section: "maintenance"), property_unit_workspace_path(property, section: "maintenance")].each do |path|
      get path, params: { status: "new", q: "Kitchen" }
      expect(response.body).to include("Fictional leaking tap", "data-maintenance-id=\"#{request.id}\"")
      get path, params: { status: "completed" }
      expect(response.body).not_to include("Fictional leaking tap")
    end
    get property_project_path(property, section: "maintenance")
    expect(response.body).to include("Fictional leaking tap")
  end

  it "uses explicit occupancy and preserves the single existing rental record" do
    get property_project_path(property, section: "units"), params: { occupancy: "vacant" }
    expect(response.body).not_to include("Open unit")
    get property_project_path(property, section: "units"), params: { occupancy: "occupied", q: "Resident" }
    expect(response.body).to include("Open unit", "Fictional Resident")
    property.update!(occupancy_status: "unknown")
    get property_project_path(property, section: "units"), params: { occupancy: "vacant" }
    expect(response.body).not_to include("Open unit")
  end

  it "reports filtered rent balances without counting deposits or other organizations" do
    RentEntry.create!(account: account, tenant: tenant, property: property, period: Date.current, amount_due: 500, amount_paid: 125)
    RentEntry.create!(account: account, tenant: tenant, property: property, period: Date.current, charge_type: "security_deposit", amount_due: 900, amount_paid: 0)
    get property_project_path(property, section: "payments")
    expect(response.body).to include("KES 500.00", "KES 125.00", "KES 375.00", "Security deposit")
    get property_unit_workspace_path(property, section: "payments"), params: { period: "all" }
    expect(response.body).to include("KES 375.00")
    get property_project_path(property, section: "payments"), params: { period: "2026-99" }
    expect(response).to have_http_status(:bad_request)
    get property_unit_workspace_path(property, section: "payments"), params: { period: "2026-99" }
    expect(response).to have_http_status(:bad_request)
  end

  it "keeps scoped forms in context and returns a saved tenant to the same unit" do
    get new_property_tenant_path, params: { property_id: property.id, manager_workspace: "1", workspace_level: "unit" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('name="context_property_id"', 'name="manager_workspace"')
    expect(response.body).not_to include("Restricted property")
    post property_tenants_path, params: { manager_workspace: "1", workspace_level: "unit", context_property_id: property.id, tenant: { property_id: property.id, name: "Fictional New Resident" } }
    expect(response).to redirect_to(property_unit_workspace_path(property, section: "tenants"))
    expect(Tenant.find_by!(name: "Fictional New Resident").property).to eq(property)
  end

  it "denies foreign property context and tenant access to manager workspaces" do
    get property_project_path(other_property)
    expect(response).to have_http_status(:not_found)
    get property_unit_workspace_path(other_property)
    expect(response).to have_http_status(:not_found)
    get new_property_tenant_path, params: { context_property_id: other_property.id, manager_workspace: "1" }
    expect(response).to have_http_status(:not_found)
    resident = create_authenticated_user(role: "guest")
    TenantAccess.create!(account: account, tenant: tenant, user: resident, active: true)
    post "/property/tenant/sign_in", params: { email: resident.email, password: "password123" }
    get property_projects_path
    expect(response).to have_http_status(:forbidden)
  end

  it "does not expose the manager workspace on another product deployment" do
    %w[inventory patient].each do |product|
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with("APP_PRODUCT").and_return(product)
      get property_projects_path
      expect(response).to have_http_status(:not_found)
      get property_unit_workspace_path(property)
      expect(response).to have_http_status(:not_found)
      expect(response.body).not_to include("Fictional Resident")
    end
  end

  it "treats an invited co-manager as an organization-wide peer and never grants unrelated property access" do
    peer = create_authenticated_user(role: "guest")
    second = Property.create!(account: account, name: "Second shared workspace property")
    post property_invitations_path, params: { email: peer.email, first_name: "Fictional", last_name: "Peer" }
    expect(response).to have_http_status(:created)
    invited = PropertyMembership.find_by!(account: account, user: peer)
    post "/property/activate", params: { kind: "manager", token: invited.generate_token_for(:activation), current_password: "password123" }
    expect(invited.reload).to be_active
    post "/property/sign_in", params: { email: peer.email, password: "password123" }
    get property_projects_path
    expect(response.body).to include(property.name, second.name)
    get property_project_path(other_property)
    expect(response).to have_http_status(:not_found)
    invited.update!(active: false)
    get property_projects_path
    expect(response).to have_http_status(:forbidden)
  end
end
