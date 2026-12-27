require "rails_helper"
RSpec.describe "Explicit Property roles", type: :request do
  let!(:account) { Account.create!(name: "Fictional property workspace", account_type: "enterprise_merchant") }
  let!(:manager) { create_authenticated_user(role: "guest") }
  let!(:property) { Property.create!(account: account, name: "Fictional house", notes: "Internal property notes") }
  let!(:tenant) { Tenant.create!(account: account, property: property, name: "Fictional tenant", notes: "Private tenant notes") }
  def login(user, tenant: false)
    post tenant ? "/property/tenant/sign_in" : "/property/sign_in", params: { email: user.email, password: "password123" }
  end
  it "requires an explicit Property grant even for Inventory managers and clinic physicians" do
    account.add_member!(manager, role: "manager")
    ClinicMembership.create!(account: account, user: manager, roles: ["physician"])
    login(manager)
    get property_root_path
    expect(response).to have_http_status(:forbidden)
    PropertyMembership.create!(account: account, user: manager)
    get property_root_path
    expect(response).to redirect_to(property_projects_path)
    follow_redirect!
    expect(response.body).to include("Projects", "Fictional house")
    get property_properties_path
    expect(response.body).to include("Fictional house")
  end
  it "restricts tenants to their own property/contact and enforces access revocation" do
    user = create_authenticated_user(role: "guest")
    access = TenantAccess.create!(account: account, tenant: tenant, user: user, active: true)
    login(user, tenant: true)
    get "/property/tenant"
    expect(response.body).to include("Fictional house", "Fictional tenant")
    expect(response.body).not_to include("Internal property notes", "Private tenant notes")
    patch "/property/tenant", params: { tenant: { phone: "555-0100", property_id: -1, name: "Forged", notes: "Injected" } }
    expect(tenant.reload.phone).to eq("555-0100")
    expect(tenant.name).to eq("Fictional tenant")
    expect(tenant.property).to eq(property)
    post property_properties_path, params: { property: { name: "Denied" } }
    expect(response).to have_http_status(:forbidden)
    access.update!(active: false)
    get "/property/tenant"
    expect(response).to have_http_status(:forbidden)
    expect(user.account_memberships).to be_empty
  end
  it "preserves existing shared passwords during invitation activation and prevents token reuse" do
    PropertyMembership.create!(account: account, user: manager)
    user = create_authenticated_user(role: "guest")
    login(manager)
    post property_invitations_path, params: { tenant_id: tenant.id, email: user.email }
    expect(response).to have_http_status(:created)
    access = TenantAccess.sole
    token = access.generate_token_for(:activation)
    post "/property/activate", params: { kind: "tenant", token: token, password: "ForgedPassword123!", password_confirmation: "ForgedPassword123!" }
    expect(response).to have_http_status(:unprocessable_content)
    expect(access.reload).not_to be_active
    post "/property/activate", params: { kind: "tenant", token: token, current_password: "password123" }
    expect(access.reload).to be_active
    expect(user.reload.authenticate("password123")).to eq(user)
    get "/property/activate", params: { kind: "tenant", token: token }
    expect(response).to have_http_status(:not_found)
  end
  it "creates only the Property Manager role and scopes all record lookups" do
    post "/property/sign_up", params: { user: { first_name: "Fictional", last_name: "NewManager", email: "new-property@example.org", password: "FictionalProperty123!", password_confirmation: "FictionalProperty123!" }, workspace_name: "New property workspace" }
    user = User.find_by!(email: "new-property@example.org")
    expect(user.role).to eq("guest")
    expect(user.property_memberships.count).to eq(1)
    expect(user.account_memberships).to be_empty
    expect(user.clinic_memberships).to be_empty
    get property_property_path(property)
    expect(response).to have_http_status(:not_found)
    post property_tenants_path, params: { tenant: { property_id: property.id, name: "Invalid" } }
    expect(response).to have_http_status(:not_found)
    expect(Tenant.count).to eq(1)
  end
  it "can resend an unactivated new-account invitation without requiring an unreachable generated password" do
    PropertyMembership.create!(account: account, user: manager)
    login(manager)
    post property_invitations_path, params: { tenant_id: tenant.id, email: "pending-property@example.org" }
    first = TenantAccess.sole
    old_token = first.generate_token_for(:activation)
    post property_invitations_path, params: { tenant_id: tenant.id, email: "pending-property@example.org" }
    replacement = TenantAccess.order(:id).last
    expect(replacement).not_to be_requires_existing_password
    get "/property/activate", params: { kind: "tenant", token: old_token }
    expect(response).to have_http_status(:not_found)
    post "/property/activate", params: { kind: "tenant", token: replacement.generate_token_for(:activation), password: "FictionalReplacement123!", password_confirmation: "FictionalReplacement123!" }
    expect(replacement.reload).to be_active
  end
  it "switches only explicitly authorized roles and never falls back after tenancy revocation" do
    manager_grant = PropertyMembership.create!(account: account, user: manager)
    tenant_grant = TenantAccess.create!(account: account, tenant: tenant, user: manager, active: true)
    login(manager)
    get property_root_path
    expect(response).to redirect_to(property_workspace_path)
    patch property_workspace_path, params: { kind: "tenant", grant_id: tenant_grant.id }
    get property_root_path
    expect(response.body).to include("My tenancy overview")
    get property_properties_path
    expect(response).to have_http_status(:forbidden)
    tenant_grant.update!(active: false)
    get property_root_path
    expect(response).to have_http_status(:forbidden)
    patch property_workspace_path, params: { kind: "manager", grant_id: manager_grant.id }
    get property_properties_path
    expect(response).to have_http_status(:ok)
  end

  it "supports one-use recovery and invalidates old Property sessions" do
    PropertyMembership.create!(account: account, user: manager)
    login(manager)
    token = manager.generate_token_for(:property_password_reset)
    expect do
      post "/property/password", params: { email: manager.email }
    end.to change { ActionMailer::Base.deliveries.size }.by(1)
    patch "/property/password", params: { token: token, password: "FictionalRecovered123!", password_confirmation: "FictionalRecovered123!" }
    expect(manager.reload.authenticate("FictionalRecovered123!")).to eq(manager)
    get property_root_path
    expect(response).to redirect_to("/property/sign_in")
    patch "/property/password", params: { token: token, password: "FictionalOther123!", password_confirmation: "FictionalOther123!" }
    expect(response).to have_http_status(:not_found)
  end
end
