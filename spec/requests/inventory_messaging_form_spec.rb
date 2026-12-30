require "rails_helper"

RSpec.describe "Inventory rendered conversation form", type: :request do
  it "posts the rendered message field through the existing scoped controller" do
    customer = create_authenticated_user(role: "customer")
    supplier = Supplier.create!(name: "Rendered message storefront")
    conversation = Conversation.create!(customer: customer, supplier: supplier, subject: "Fictional order question")
    login_as(customer)
    get conversation_path(conversation)
    expect(response).to have_http_status(:ok)
    form = Nokogiri::HTML(response.body).at_css("form[action='#{conversation_path(conversation)}']")
    field = form.at_css("textarea")
    expect(field["name"]).to eq("message[body]")
    submitted = Rack::Utils.parse_nested_query(URI.encode_www_form(field["name"] => "Fictional scoped reply"))
    expect do
      post form["action"], params: submitted
    end.to change { conversation.messages.count }.by(1)
    expect(conversation.messages.last.sender).to eq(customer)
    expect(response).to redirect_to(conversation_path(conversation))
  end
end
