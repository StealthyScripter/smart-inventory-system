require "rails_helper"

RSpec.describe "Inventory contextual form presentation", type: :request do
  it "renders the existing authorized form in a Turbo dialog without bypassing write permissions" do
    owner = create_authenticated_user(role: "supplier")
    account = Account.create_with_owner!(creator: owner, name: "Dialog business", account_type: "enterprise_merchant")
    supplier = Supplier.create!(name: "Dialog storefront")
    MerchantProfile.create!(account: account, supplier: supplier, display_name: account.name)
    login_as(owner)
    get new_merchant_product_path, headers: { "Turbo-Frame" => "inventory-modal-form" }
    expect(response).to have_http_status(:ok)
    form = Nokogiri::HTML(response.body)
    expect(form.at_css("turbo-frame#inventory-modal-form form[action='/merchant/products']")).to be_present
    expect(form.at_css(".sidebar")).to be_nil
    get new_merchant_product_path
    expect(Nokogiri::HTML(response.body).at_css(".sidebar")).to be_present

    cashier = create_authenticated_user(role: "guest", email: "dialog-cashier@example.test")
    account.add_member!(cashier, role: "cashier")
    login_as(cashier)
    get new_merchant_product_path, headers: { "Turbo-Frame" => "inventory-modal-form" }
    expect(response).to have_http_status(:forbidden)
    expect(Nokogiri::HTML(response.body).at_css("input[name='product[name]']")).to be_nil
  end
end
