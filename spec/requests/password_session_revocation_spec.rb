require "rails_helper"

RSpec.describe "Credential-bound existing sessions", type: :request do
  let!(:user) { create_authenticated_user(role: "customer") }

  it "revokes an existing Inventory session after an operator changes its password" do
    login_as(user)
    get customer_orders_path
    expect(response).to have_http_status(:ok)
    user.update!(password: "FictionalReset123!", password_confirmation: "FictionalReset123!")
    get customer_orders_path
    expect(response).to redirect_to(login_path)
    post customers_sign_in_path, params: { email: user.email, password: "password123" }
    expect(response).to have_http_status(:unprocessable_content)
    post customers_sign_in_path, params: { email: user.email, password: "FictionalReset123!" }
    get customer_orders_path
    expect(response).to have_http_status(:ok)
  end

  it "retains a valid session after a permitted contact change" do
    login_as(user)
    user.update!(first_name: "Fictional Updated")
    get customer_orders_path
    expect(response).to have_http_status(:ok)
  end
end
