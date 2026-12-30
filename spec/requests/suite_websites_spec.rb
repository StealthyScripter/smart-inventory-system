require "rails_helper"

RSpec.describe "Explicit public website boundaries", type: :request do
  let!(:account) { Account.create!(name: "Private organization name", account_type: "enterprise_merchant") }
  let!(:property) { Property.create!(account: account, name: "Private building name", notes: "PRIVATE OWNER NOTES", address: "Private address") }
  let!(:other_account) { Account.create!(name: "Another private organization", account_type: "enterprise_merchant") }
  let!(:other_property) { Property.create!(account: other_account, name: "Unpublished building") }
  let(:site) { { "kind" => "property", "account_id" => account.id, "property_id" => property.id, "public" => { "name" => "Published fictional home", "location" => "Approved public location", "amenities" => ["Approved courtyard"] } } }

  [
    ["manager", "property", "/property/sign_in", "springhouse.smartproperty.suite.localhost:3381"],
    ["tenant", "property", "/property/tenant/sign_in", "springhouse.smartproperty.suite.localhost:3381"],
    ["physician", "patient", "/patient/sign_in", "uzimahc.smartpatient.suite.localhost:3382"],
    ["administrator", "patient", "/patient/sign_in", "uzimahc.smartpatient.suite.localhost:3382"],
    ["patient", "patient", "/patient/portal/sign_in", "uzimahc.smartpatient.suite.localhost:3382"]
  ].each do |role, product, path, hostname|
    it "keeps #{role} public links, Turbo login form, errors and redirects on #{hostname}" do
      user = create_authenticated_user(role: "guest")
      realm = product == "property" ? site : { "kind" => "healthcare", "account_id" => account.id, "public" => {} }
      case role
      when "manager"
        PropertyMembership.create!(account: account, user: user)
      when "tenant"
        tenant = Tenant.create!(account: account, property: property, name: "Fictional resident")
        TenantAccess.create!(account: account, tenant: tenant, user: user, active: true)
      when "patient"
        patient = Patient.create!(account: account, name: "Fictional patient")
        PatientAccess.create!(account: account, patient: patient, user: user, active: true)
      else
        ClinicMembership.create!(account: account, user: user, roles: [role])
      end
      host! hostname
      environment = { SuiteWebsites::ENV_KEY => realm }
      get "/", env: environment
      expect(Nokogiri::HTML(response.body).css("a").map { |link| link["href"] }).to include(path)
      get path, env: environment
      expect(Nokogiri::HTML(response.body).at_css("form input[name='password']").ancestors("form").first["action"]).to eq(path)
      expect(response.body).not_to include("localhost:3001", "localhost:3002")
      post path, params: { email: user.email, password: "incorrect" }, env: environment, headers: { "Accept" => "text/vnd.turbo-stream.html, text/html" }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Invalid email or password")
      expect(Nokogiri::HTML(response.body).at_css("form input[name='password']").ancestors("form").first["action"]).to eq(path)
      post path, params: { email: user.email, password: "password123" }, env: environment, headers: { "Accept" => "text/vnd.turbo-stream.html, text/html" }
      expect(response).to have_http_status(:see_other)
      expect(response.location).to start_with("http://#{hostname}/#{product}")
    end
  end

  it "binds localhost only to an explicitly selected existing organization website" do
    configured = SuiteWebsites::Configuration.new(root_domain: "suite.localhost", product: "property", sites: { "springhouse.smartproperty" => site }, local_site: "springhouse.smartproperty")
    expect(configured.resolve("localhost")).to eq(configured.resolve("springhouse.smartproperty.suite.localhost"))
    expect(configured.resolve("unknown.suite.localhost")).to be_nil
    expect { SuiteWebsites::Configuration.new(root_domain: "suite.localhost", product: "property", sites: { "springhouse.smartproperty" => site }, local_site: "unassigned.smartproperty") }.to raise_error(ArgumentError)
    expect { SuiteWebsites::Configuration.new(root_domain: "suite.localhost", product: "property", sites: { "smartproperty" => { "kind" => "property_software" } }, local_site: "smartproperty") }.to raise_error(ArgumentError)
  end

  it "renders only the explicitly approved property information, never private fields or occupancy" do
    get "/", env: { SuiteWebsites::ENV_KEY => site }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Published fictional home", "Approved public location", "Approved courtyard", "/property/tenant/sign_in")
    expect(response.body).not_to include("Private building name", "Private organization name", "PRIVATE OWNER NOTES", "Private address", "Unpublished building", "Available</span>")
    expect(response.body).not_to include("public-form", "Preview inquiry")
  end

  it "cannot publish another account's property by changing its configured identifier" do
    get "/", env: { SuiteWebsites::ENV_KEY => site.merge("property_id" => other_property.id) }
    expect(response).to have_http_status(:not_found)
  end

  it "ignores public property selector parameters and escapes public copy" do
    get "/", params: { property_id: other_property.id, account_id: other_account.id }, env: { SuiteWebsites::ENV_KEY => site.merge("public" => { "name" => "<script>alert('public')</script>" }) }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("&lt;script&gt;")
    expect(response.body).not_to include("<script>alert", "Unpublished building")
  end

  it "separates corporate, software and healthcare presentation" do
    get "/", env: { SuiteWebsites::ENV_KEY => { "kind" => "company", "public" => {} } }
    expect(response.body).to include("SmartSuite", "Smart Inventory", "Smart Property", "Smart Patient")
    %w[property patient].each do |product|
      get "/", env: { SuiteWebsites::ENV_KEY => { "kind" => "#{product}_software", "public" => {} } }
      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include("Springhouse", "Uzima", "Available residences", "PRIVATE OWNER NOTES")
    end
    get "/", env: { SuiteWebsites::ENV_KEY => { "kind" => "healthcare", "account_id" => account.id, "public" => { "name" => "Fictional published clinic", "services" => ["Approved service"], "hours" => ["Monday 09:00–12:00"] } } }
    expect(response.body).to include("Fictional published clinic", "Approved service", "Monday 09:00–12:00", "/patient/portal/sign_in")
    expect(response.body).not_to include("Private organization name", "Unpublished building")
  end

  it "keeps an authenticated manager within the host organization without narrowing their authorized properties" do
    manager = create_authenticated_user(role: "guest")
    PropertyMembership.create!(account: account, user: manager)
    PropertyMembership.create!(account: other_account, user: manager)
    same_org = Property.create!(account: account, name: "Second authorized house")
    post "/property/sign_in", params: { email: manager.email, password: "password123" }
    get "/property/projects", env: { SuiteWebsites::ENV_KEY => site }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(property.name, same_org.name)
    expect(response.body).not_to include(other_property.name)
    get property_project_path(other_property), env: { SuiteWebsites::ENV_KEY => site }
    expect(response).to have_http_status(:not_found)
  end

  it "does not grant private property access to public visitors" do
    get property_project_path(property), env: { SuiteWebsites::ENV_KEY => site }
    expect(response).to redirect_to("/property/sign_in")
  end

  it "serves only the current website's explicitly published photograph" do
    Dir.mktmpdir("suite-public-photo") do |directory|
      File.binwrite(File.join(directory, "approved.png"), "fictional public image")
      File.binwrite(File.join(directory, "other.png"), "other website image")
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with("SUITE_PUBLIC_ASSETS_ROOT").and_return(directory)
      published = site.merge("public" => site.fetch("public").merge("photograph" => "/suite-public/approved.png"))
      get "/suite-public/approved.png", env: { SuiteWebsites::ENV_KEY => published }
      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq("image/png")
      get "/suite-public/other.png", env: { SuiteWebsites::ENV_KEY => published }
      expect(response).to have_http_status(:not_found)
      get "/suite-public/approved.png"
      expect(response).to have_http_status(:not_found)
    end
  end

  it "prevents a clinic membership from crossing the healthcare host's organization" do
    physician = create_authenticated_user(role: "guest")
    ClinicMembership.create!(account: other_account, user: physician, roles: ["physician"])
    post "/patient/sign_in", params: { email: physician.email, password: "password123" }
    get "/patient/patients", env: { SuiteWebsites::ENV_KEY => { "kind" => "healthcare", "account_id" => account.id, "public" => {} } }
    expect(response).to have_http_status(:forbidden)
  end

  it "prevents an independent patient identity from crossing healthcare organizations" do
    user = create_authenticated_user(role: "guest")
    patient = Patient.create!(account: other_account, name: "Fictional restricted patient")
    PatientAccess.create!(account: other_account, patient: patient, user: user, active: true)
    post "/patient/portal/sign_in", params: { email: user.email, password: "password123" }
    get "/patient/portal", env: { SuiteWebsites::ENV_KEY => { "kind" => "healthcare", "account_id" => account.id, "public" => {} } }
    expect(response).to have_http_status(:forbidden)
    expect(response.body).not_to include(patient.name)
  end

  it "keeps a tenant within the explicitly assigned property realm" do
    second = Property.create!(account: account, name: "Another authorized property")
    user = create_authenticated_user(role: "guest")
    tenant = Tenant.create!(account: account, property: second, name: "Fictional second home resident")
    access = TenantAccess.create!(account: account, tenant: tenant, user: user, active: true)
    post "/property/tenant/sign_in", params: { email: user.email, password: "password123" }
    get "/property/tenant", env: { SuiteWebsites::ENV_KEY => site }
    expect(response).to have_http_status(:forbidden)
    expect(access.reload).to be_active
    get "/property/tenant", env: { SuiteWebsites::ENV_KEY => site.merge("property_id" => second.id) }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(tenant.name)
  end

  it "rejects another organization's valid recovery token without changing credentials in either realm" do
    %w[property patient].each do |product|
      user = create_authenticated_user(role: "guest")
      if product == "property"
        PropertyMembership.create!(account: other_account, user: user)
      else
        ClinicMembership.create!(account: other_account, user: user, roles: ["physician"])
      end
      token = user.generate_token_for(product == "property" ? :property_password_reset : :clinic_password_reset)
      binding = product == "property" ? site : { "kind" => "healthcare", "account_id" => account.id, "public" => {} }
      before = user.password_digest
      get "/#{product}/password/edit", params: { token: token }, env: { SuiteWebsites::ENV_KEY => binding }
      expect(response).to have_http_status(:not_found)
      patch "/#{product}/password", params: { token: token, password: "Fictional-reset-2026!", password_confirmation: "Fictional-reset-2026!" }, env: { SuiteWebsites::ENV_KEY => binding }
      expect(response).to have_http_status(:not_found)
      expect(user.reload.password_digest).to eq(before)
      expect { post "/#{product}/password", params: { email: user.email }, env: { SuiteWebsites::ENV_KEY => binding } }.not_to change { ActionMailer::Base.deliveries.size }
    end
  end

  it "retains the existing valid password-recovery workflow within its assigned realm" do
    %w[property patient].each do |product|
      user = create_authenticated_user(role: "guest")
      if product == "property"
        PropertyMembership.create!(account: account, user: user)
      else
        ClinicMembership.create!(account: account, user: user, roles: ["physician"])
      end
      token = user.generate_token_for(product == "property" ? :property_password_reset : :clinic_password_reset)
      binding = product == "property" ? site : { "kind" => "healthcare", "account_id" => account.id, "public" => {} }
      get "/#{product}/password/edit", params: { token: token }, env: { SuiteWebsites::ENV_KEY => binding }
      expect(response).to have_http_status(:ok)
      patch "/#{product}/password", params: { token: token, password: "Fictional-reset-2026!", password_confirmation: "Fictional-reset-2026!" }, env: { SuiteWebsites::ENV_KEY => binding }
      expect(response).to have_http_status(:see_other)
      expect(user.reload.authenticate("Fictional-reset-2026!")).to be_truthy
    end
  end

  it "rejects cross-organization invitation activation without granting access in either realm" do
    [["property", "manager"], ["property", "tenant"], ["patient", "staff"], ["patient", "patient"]].each do |product, kind|
      user = create_authenticated_user(role: "guest")
      attributes = { account: other_account, user: user, active: false, invited_at: Time.current, requires_existing_password: true }
      invitation = case kind
      when "manager" then PropertyMembership.create!(attributes)
      when "tenant" then TenantAccess.create!(attributes.merge(tenant: Tenant.create!(account: other_account, property: other_property, name: "Fictional invite resident")))
      when "staff" then ClinicMembership.create!(attributes.merge(roles: ["physician"]))
      else PatientAccess.create!(attributes.merge(patient: Patient.create!(account: other_account, name: "Fictional invite patient")))
      end
      token = invitation.generate_token_for(:activation)
      binding = product == "property" ? site : { "kind" => "healthcare", "account_id" => account.id, "public" => {} }
      get "/#{product}/activate", params: { kind: kind, token: token }, env: { SuiteWebsites::ENV_KEY => binding }
      expect(response).to have_http_status(:not_found)
      post "/#{product}/activate", params: { kind: kind, token: token, current_password: "password123" }, env: { SuiteWebsites::ENV_KEY => binding }
      expect(response).to have_http_status(:not_found)
      expect(invitation.reload).not_to be_active
      expect(user.reload.authenticate("password123")).to be_truthy
    end
  end

  it "binds tenant invitation activation to its property realm and preserves valid activation" do
    second = Property.create!(account: account, name: "Another invited home")
    user = create_authenticated_user(role: "guest")
    tenant = Tenant.create!(account: account, property: second, name: "Fictional invited resident")
    invitation = TenantAccess.create!(account: account, tenant: tenant, user: user, active: false, invited_at: Time.current, requires_existing_password: true)
    token = invitation.generate_token_for(:activation)
    post "/property/activate", params: { kind: "tenant", token: token, current_password: "password123" }, env: { SuiteWebsites::ENV_KEY => site }
    expect(response).to have_http_status(:not_found)
    expect(invitation.reload).not_to be_active
    binding = site.merge("property_id" => second.id)
    get "/property/activate", params: { kind: "tenant", token: token }, env: { SuiteWebsites::ENV_KEY => binding }
    expect(response).to have_http_status(:ok)
    post "/property/activate", params: { kind: "tenant", token: token, current_password: "password123" }, env: { SuiteWebsites::ENV_KEY => binding }
    expect(response).to have_http_status(:see_other)
    expect(invitation.reload).to be_active
    expect(user.reload.authenticate("password123")).to be_truthy
  end
end

RSpec.describe SuiteWebsites::Configuration do
  def configuration(sites, product: "property", root: "pilot.example.test")
    described_class.new(root_domain: root, sites: sites, product: product)
  end

  it "requires exact assigned hosts and returns 404 for unknown hosts or forged host suffixes" do
    config = configuration({ "springhouse.smartproperty" => { "kind" => "property", "account_id" => 12, "property_id" => 34 } })
    downstream = ->(env) { [200, {}, [env.fetch(SuiteWebsites::ENV_KEY).fetch("property_id").to_s]] }
    boundary = SuiteWebsites::HostBoundary.new(downstream, config)
    expect(boundary.call(Rack::MockRequest.env_for("https://springhouse.smartproperty.pilot.example.test/"))).to eq([200, {}, ["34"]])
    %w[unknown.smartproperty.pilot.example.test springhouse.smartproperty.pilot.example.test.evil.test].each do |host|
      expect(boundary.call(Rack::MockRequest.env_for("https://#{host}/")).first).to eq(404)
    end
    %w[/inventory /merchant /catalog /login /patient/patients].each do |path|
      expect(boundary.call(Rack::MockRequest.env_for("https://springhouse.smartproperty.pilot.example.test#{path}")).first).to eq(404)
    end
  end

  it "rejects inferred identity, cross-application mappings and private attachment publication" do
    expect { configuration({ "springhouse.smartproperty" => { "kind" => "property" } }) }.to raise_error(ArgumentError)
    expect { configuration({ "clinic.smartpatient" => { "kind" => "healthcare", "account_id" => 1 } }) }.to raise_error(ArgumentError)
    site = { "kind" => "property", "account_id" => 1, "property_id" => 2, "public" => { "photograph" => "/rails/active_storage/blobs/private" } }
    expect { configuration({ "springhouse.smartproperty" => site }) }.to raise_error(ArgumentError)
    expect { configuration({ "springhouse.smartproperty" => site.merge("public" => { "notes" => "private" }) }) }.to raise_error(ArgumentError)
    expect { configuration({ "springhouse.smartproperty" => { "kind" => "property_software" } }) }.to raise_error(ArgumentError)
    expect { configuration({ "smartproperty" => { "kind" => "company" } }) }.to raise_error(ArgumentError)
  end

  it "supports a different root domain and multiple explicitly assigned properties" do
    sites = { "alpha.smartproperty" => { "kind" => "property", "account_id" => 1, "property_id" => 2 }, "beta.smartproperty" => { "kind" => "property", "account_id" => 1, "property_id" => 3 } }
    config = configuration(sites, root: "suite.localhost")
    expect(config.resolve("alpha.smartproperty.suite.localhost")["property_id"]).to eq(2)
    expect(config.resolve("beta.smartproperty.suite.localhost")["property_id"]).to eq(3)
    expect(config.resolve("alpha.smartproperty.pilot.example.test")).to be_nil
  end

  it "rejects a forged forwarded hostname even when both property hosts are assigned" do
    sites = { "alpha.smartproperty" => { "kind" => "property", "account_id" => 1, "property_id" => 2 }, "beta.smartproperty" => { "kind" => "property", "account_id" => 1, "property_id" => 3 } }
    config = configuration(sites)
    boundary = SuiteWebsites::HostBoundary.new(->(_env) { [200, {}, ["selected"]] }, config)
    env = Rack::MockRequest.env_for("https://alpha.smartproperty.pilot.example.test/")
    env["HTTP_X_FORWARDED_HOST"] = "beta.smartproperty.pilot.example.test"
    expect(boundary.call(env).first).to eq(404)
  end
end
