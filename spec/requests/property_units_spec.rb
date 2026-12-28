require "rails_helper"
RSpec.describe "Property rental units", type: :request do
  let!(:account) { Account.create!(name: "Fictional unit owner", account_type: "enterprise_merchant") }
  let!(:manager) { create_authenticated_user(role: "guest") }
  let!(:property) { Property.create!(account: account, name: "Fictional Court") }
  before do
    PropertyMembership.create!(account: account, user: manager)
    post "/property/sign_in", params: { email: manager.email, password: "password123" }
  end

  it "supports standalone compatibility and independently scoped unit records and totals" do
    first = property.default_rental_unit
    expect(first.name).to eq("Whole property")
    first.update!(name: "A1", rental_amount: 500)
    second = property.property_units.create!(account: account, name: "B2", rental_amount: 700)
    tenants = [first, second].map.with_index { |unit, i| Tenant.create!(account: account, property: property, property_unit: unit, name: "Fictional Resident #{i}") }
    tenants.each_with_index do |tenant, i|
      RentEntry.create!(account: account, property: property, tenant: tenant, period: Date.current, amount_due: [500, 700][i], amount_paid: 0)
      MaintenanceRequest.create!(account: account, property: property, tenant: tenant, reporter: manager, title: "Fictional unit request #{i}", description: "Fictional issue", reported_on: Date.current, contact_channel: "phone")
    end
    get property_rental_unit_path(property, unit_id: first.id, section: "payments")
    expect(response.body).to include("500.00", tenants.first.name)
    expect(response.body).not_to include(tenants.last.name, "700.00")
    get property_rental_unit_path(property, unit_id: second.id, section: "maintenance")
    expect(response.body).to include("Fictional unit request 1")
    expect(response.body).not_to include("Fictional unit request 0")
    get new_property_rent_entry_path(property_id: property.id, manager_workspace: "1", context_property_id: property.id, context_unit_id: second.id, workspace_level: "unit")
    page = Nokogiri::HTML(response.body)
    expect(page.at_css("input[name=context_unit_id]")["value"]).to eq(second.id.to_s)
    expect(page.css("select[name=\"rent_entry[tenant_id]\"] option").map(&:text)).to include(tenants.last.name)
    expect(page.css("select[name=\"rent_entry[tenant_id]\"] option").map(&:text)).not_to include(tenants.first.name)
    get property_project_path(property, section: "payments")
    expect(response.body).to include("1,200.00", *tenants.map(&:name))
    get property_project_path(property, section: "maintenance")
    expect(response.body).to include("Fictional unit request 0", "Fictional unit request 1", "A1", "B2")
    get property_project_path(property, section: "maintenance", q: "B2")
    expect(response.body).to include("Fictional unit request 1")
    expect(response.body).not_to include("Fictional unit request 0")
    get property_unit_workspace_path(property)
    expect(response).to redirect_to(property_project_path(property, section: "units"))
  end

  it "rejects cross-unit tenancy, cross-property and cross-organization associations" do
    first = property.default_rental_unit
    tenant = Tenant.create!(account: account, property: property, name: "Fictional original")
    second = property.property_units.create!(account: account, name: "B2")
    invalid = RentEntry.new(account: account, property: property, tenant: tenant, property_unit: second, period: Date.current, amount_due: 10)
    expect(invalid).not_to be_valid
    foreign = Property.create!(account: account, name: "Other property")
    post property_tenants_path, params: { tenant: { property_id: property.id, property_unit_id: foreign.default_rental_unit.id, name: "Wrong unit" } }
    expect(response).to have_http_status(:unprocessable_content)
    other = Account.create!(name: "Foreign", account_type: "enterprise_merchant")
    unit = Property.create!(account: other, name: "Foreign house").default_rental_unit
    get property_rental_unit_path(property, unit_id: unit.id)
    expect(response).to have_http_status(:not_found)
    expect { tenant.update!(property_unit: second) }.to raise_error(ActiveRecord::RecordInvalid)
    expect(tenant.reload.effective_property_unit).to eq(first)
  end

  it "retains legacy null links without rewriting rows and prevents SQL deletion or reassignment" do
    tenant = Tenant.create!(account: account, property: property, name: "Fictional legacy")
    # Fixture for pre-migration null association, created directly before guards are installed in upgrade rehearsals.
    expect(property.default_rental_unit.records(Tenant)).to include(tenant)
    second = property.property_units.create!(account: account, name: "Second")
    expect { Tenant.transaction(requires_new: true) { tenant.update_columns(property_unit_id: second.id) } }.to raise_error(ActiveRecord::StatementInvalid)
    expect { PropertyUnit.transaction(requires_new: true) { property.default_rental_unit.delete } }.to raise_error(ActiveRecord::StatementInvalid)
  end

  it "adds and edits units through existing organization-authorized contextual actions" do
    post property_units_path, params: { property_unit: { property_id: property.id, name: "A1", rental_amount: "500", occupancy_status: "vacant" } }
    expect(response).to have_http_status(:see_other)
    expect(property.property_units.count).to eq(1)
    post property_units_path, params: { property_unit: { property_id: property.id, name: "B2", rental_amount: "750" } }
    expect(property.property_units.count).to eq(2)
    unit = property.property_units.find_by!(name: "B2")
    patch property_unit_path(unit), params: { property_unit: { rental_amount: "800", lock_version: unit.lock_version } }
    expect(unit.reload.rental_amount).to eq(800)
  end
  it "keeps tenants isolated between units in the same property" do
    first = property.default_rental_unit
    second = property.property_units.create!(account: account, name: "Separate unit")
    tenant = Tenant.create!(account: account, property: property, property_unit: first, name: "Fictional first tenant")
    other = Tenant.create!(account: account, property: property, property_unit: second, name: "Fictional second tenant")
    resident = create_authenticated_user(role: "guest")
    TenantAccess.create!(account: account, tenant: tenant, user: resident, active: true)
    own = MaintenanceRequest.create!(account: account, property: property, tenant: tenant, reporter: manager, title: "Fictional own repair", description: "First only", reported_on: Date.current, contact_channel: "phone")
    foreign = MaintenanceRequest.create!(account: account, property: property, tenant: other, reporter: manager, title: "Fictional other repair", description: "Second only", reported_on: Date.current, contact_channel: "phone")
    post "/property/sign_in", params: { email: resident.email, password: "password123" }
    get "/property/tenant/maintenance_requests/#{own.id}"
    expect(response).to have_http_status(:ok)
    get "/property/tenant/maintenance_requests/#{foreign.id}"
    expect(response).to have_http_status(:not_found)
    expect(foreign.reload.tenant).to eq(other)
  end
  it "preserves the existing standalone unit-number length limit" do
    legacy_number = "L" * 500
    legacy = Property.create!(account: account, name: "Fictional long standalone identifier", unit_number: legacy_number)
    expect(legacy.default_rental_unit.name).to eq(legacy_number)
    legacy.default_rental_unit.update!(rental_amount: 500)
    expect(legacy.reload.unit_number).to eq(legacy_number)
  end
end
