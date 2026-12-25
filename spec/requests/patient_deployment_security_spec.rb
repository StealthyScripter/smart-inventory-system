require "rails_helper"
RSpec.describe "Patient deployment security", type: :request do
  it "permits nonce-authorized importmaps while retaining strict script policy and same-origin form protection" do
    get "/patient/sign_in"
    expect(response.headers["Referrer-Policy"]).to eq("same-origin")
    policy = response.headers.fetch("Content-Security-Policy")
    nonce = policy.match(/script-src[^;]*'nonce-([^']+)'/)[1]
    expect(nonce).to be_present
    expect(policy).not_to include("script-src 'unsafe-inline'")
    expect(response.body).to include("nonce=\"#{nonce}\"")
    get "/patient/password/new"
    expect(response.headers["Content-Security-Policy"]).to include("'nonce-#{nonce}'")
  end

  it "creates an administration-only practice without Inventory or clinical roles" do
    post "/patient/sign_up", params: { user: { first_name: "Fictional", last_name: "PracticeAdmin", email: "fictional-new-practice@example.org", password: "FictionalPractice123!", password_confirmation: "FictionalPractice123!", role: "admin" }, clinic_name: "Fictional isolated new practice" }
    expect(response).to have_http_status(:see_other)
    user = User.find_by!(email: "fictional-new-practice@example.org")
    expect(user.role).to eq("guest")
    expect(user.clinic_memberships.sole.roles).to eq(["administrator"])
    expect(user.suppliers).to be_empty
    expect(user.account_memberships).to be_empty
    get "/property/properties"
    expect(response).to redirect_to("/property/sign_in")
    expect(user.property_memberships).to be_empty
    get patient_consultations_path
    expect(response).to have_http_status(:forbidden)
  end
end
