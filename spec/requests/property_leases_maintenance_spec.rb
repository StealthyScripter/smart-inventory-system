require "rails_helper"
RSpec.describe "Property leases, documents and maintenance", type: :request do
  let!(:account) { Account.create!(name: "Fictional lease workspace", account_type: "enterprise_merchant") }
  let!(:manager) { create_authenticated_user(role: "guest") }
  let!(:property) { Property.create!(account: account, name: "Fictional leased property") }
  let!(:tenant) { Tenant.create!(account: account, property: property, name: "Fictional tenant") }
  let!(:tenant_user) { create_authenticated_user(role: "guest") }
  before do
    PropertyMembership.create!(account: account, user: manager)
    TenantAccess.create!(account: account, tenant: tenant, user: tenant_user, active: true)
    login(manager)
  end
  def login(user)
    post "/property/sign_in", params: { email: user.email, password: "password123" }
  end
  def pdf
    file = Tempfile.new(["fictional-agreement", ".pdf"])
    file.binmode; file.write("%PDF-1.4\n% Fictional test lease\n%%EOF\n"); file.rewind
    Rack::Test::UploadedFile.new(file.path, "application/pdf", original_filename: "fictional-lease.pdf")
  end
  def lease_params(**extra)
    { property_id: property.id, tenant_ids: [tenant.id], start_date: Date.current, end_date: Date.current + 365,
      monthly_rent: "500.00", security_deposit: "500.00", rent_due_day: 1, status: "active", released_to_tenants: "1", notes: "Private lease notes" }.merge(extra)
  end
  it "retains lease relationships and authorized documents while blocking public/signed URL bypasses" do
    [new_property_lease_path, new_property_maintenance_request_path, new_property_condition_path].each do |path|
      get path
      expect(response.body).to include('enctype="multipart/form-data"')
    end
    roommate = Tenant.create!(account: account, property: property, name: "Fictional roommate")
    post property_leases_path, params: { property_lease: lease_params(tenant_ids: [tenant.id, roommate.id]), files: [pdf] }
    expect(response).to have_http_status(:see_other)
    lease = PropertyLease.sole
    expect(lease.tenants).to contain_exactly(tenant, roommate)
    document = lease.property_documents.sole
    get property_document_path(document)
    expect(response).to have_http_status(:ok)
    expect(response.body).to start_with("%PDF")
    login(tenant_user)
    get "/property/tenant/leases/#{lease.id}"
    expect(response.body).to include("500.0", "fictional-lease.pdf")
    expect(response.body).not_to include("Private lease notes", "Fictional roommate")
    get property_document_path(document)
    expect(response).to have_http_status(:ok)
    get rails_blob_path(document.file, only_path: true)
    expect(response).to have_http_status(:not_found)
    get rails_storage_proxy_path(document.file, only_path: true)
    expect(response).to have_http_status(:not_found)
    ActiveStorage::Current.url_options = { host: "www.example.com", protocol: "http" }
    service_url = document.file.blob.url
    get URI.parse(service_url).request_uri
    expect(response).to have_http_status(:not_found)
    outsider = create_authenticated_user(role: "guest")
    other = Tenant.create!(account: account, property: property, name: "Fictional unrelated tenant")
    TenantAccess.create!(account: account, tenant: other, user: outsider, active: true)
    login(outsider)
    get property_document_path(document)
    expect(response).to have_http_status(:not_found)
    get "/property/tenant/leases/#{lease.id}"
    expect(response).to have_http_status(:not_found)
  end
  it "records renewals and preserves finalized dates and existing documents" do
    post property_leases_path, params: { property_lease: lease_params, files: [pdf] }
    original = PropertyLease.sole
    patch property_lease_path(original), params: { property_lease: lease_params(end_date: Date.current + 500, lock_version: original.lock_version) }
    expect(response).to have_http_status(:unprocessable_content)
    expect(original.reload.end_date).to eq(Date.current + 365)
    post property_leases_path, params: { property_lease: lease_params(previous_id: original.id, start_date: original.end_date + 1, end_date: original.end_date + 366) }
    expect(PropertyLease.count).to eq(2)
    expect(PropertyLease.order(:id).last.previous).to eq(original)
    expect(original.property_documents.count).to eq(1)
    get property_leases_path
    expect(response).to have_http_status(:ok)
  end
  it "rejects cross-property tenants and disguised executable attachments without partial saves" do
    other_property = Property.create!(account: account, name: "Fictional other house")
    other_tenant = Tenant.create!(account: account, property: other_property, name: "Fictional other resident")
    post property_leases_path, params: { property_lease: lease_params(tenant_ids: [other_tenant.id]) }
    expect(response).to have_http_status(:unprocessable_content)
    expect(PropertyLease.count).to eq(0)
    file = Tempfile.new(["fictional-invalid", ".png"]); file.write("<script>bad</script>"); file.rewind
    upload = Rack::Test::UploadedFile.new(file.path, "image/png")
    post property_leases_path, params: { property_lease: lease_params, files: [upload] }
    expect(response).to have_http_status(:unprocessable_content)
    expect([PropertyLease.count, PropertyDocument.count]).to eq([0, 0])
  end
  it "binds tenant maintenance to their own tenancy and separates manager-only messages" do
    login(tenant_user)
    post "/property/tenant/maintenance_requests", params: { maintenance_request: { property_id: -1, tenant_id: -1, title: "Fictional leaking tap", description: "Fictional request", status: "closed", internal_notes: "Forged" }, files: [pdf] }
    record = MaintenanceRequest.sole
    expect([record.property, record.tenant, record.reporter, record.status, record.internal_notes]).to eq([property, tenant, tenant_user, "submitted", nil])
    post property_maintenance_messages_path(maintenance_request_id: record.id), params: { body: "Tenant progress message", internal: "1" }
    expect(MaintenanceMessage.sole).not_to be_internal
    login(manager)
    patch property_maintenance_request_path(record), params: { maintenance_request: { status: "in_progress", internal_notes: "Private manager request notes", lock_version: record.lock_version } }
    expect(record.reload.status).to eq("in_progress")
    post property_maintenance_messages_path(maintenance_request_id: record.id), params: { body: "Private manager message", internal: "1" }
    patch property_maintenance_request_path(record), params: { maintenance_request: { status: "resolved", resolution_notes: "Fictional repair completed", lock_version: record.lock_version } }
    expect(record.reload.resolved_on).to eq(Time.use_zone("Africa/Nairobi") { Date.current })
    login(tenant_user)
    get "/property/tenant/maintenance_requests/#{record.id}"
    expect(response.body).to include("Fictional repair completed", "Tenant progress message")
    expect(response.body).not_to include("Private manager message", "Private manager request notes")
    patch property_maintenance_request_path(record), params: { maintenance_request: { status: "closed" } }
    expect(response).to have_http_status(:forbidden)
  end
end
