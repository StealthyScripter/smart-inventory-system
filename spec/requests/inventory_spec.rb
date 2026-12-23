require "rails_helper"

RSpec.describe "Inventory", type: :request do
  let(:location) { Location.create!(name: "Main Store") }
  let(:user) { create_authenticated_user(role: "department_manager", location: location) }
  let(:category) { Category.create!(name: "Electronics") }
  let(:product) do
    Product.create!(
      name: "iPhone",
      sku: "IP001",
      category: category,
      reorder_point: 10,
      lead_time_days: 7,
      unit_cost: 799.00,
      selling_price: 999.00
    )
  end
  let!(:stock_level) do
    StockLevel.find_or_create_by!(product: product, location: location).tap do |record|
      record.update!(current_quantity: 50, reserved_quantity: 0)
    end
  end

  before do
    login_as(user)
  end

  describe "GET /inventory" do
    it "returns http success" do
      get inventory_path
      expect(response).to have_http_status(:success)
    end

    it "displays inventory management content" do
      get inventory_path
      expect(response.body).to include("Inventory Management")
      expect(response.body).to include("Current Stock Levels")
    end

    it "only lists stock levels for the user's assigned location" do
      other_location = Location.create!(name: "Secondary Store")
      StockLevel.find_or_create_by!(product: product, location: other_location).update!(
        current_quantity: 12,
        reserved_quantity: 0
      )

      get inventory_path

      expect(response.body).to include(%(data-location-id="#{location.id}"))
      expect(response.body).not_to include(%(data-location-id="#{other_location.id}"))
    end
  end

  describe "POST /inventory/adjust" do
    it "requires an adjustment reason" do
      post inventory_adjust_path, params: { product_id: product.id, location_id: location.id, quantity: 45 }
      expect(flash[:alert]).to include("reason")
      expect(stock_level.reload.current_quantity).to eq(50)
    end

    it "rolls back the count if recording the movement fails" do
      allow(StockMovement).to receive(:create!).and_raise(ActiveRecord::RecordInvalid)
      post inventory_adjust_path, params: { product_id: product.id, location_id: location.id, quantity: 45, reason: "Damage" }
      expect(flash[:alert]).to be_present
      expect(stock_level.reload.current_quantity).to eq(50)
      expect(StockMovement.count).to eq(0)
    end

    it "records a signed change and reason and rejects an outdated count" do
      request_data = { product_id: product.id, location_id: location.id, expected_quantity: 50, quantity: 45, reason: "Recount" }
      post inventory_adjust_path, params: request_data
      movement = StockMovement.sole
      expect([movement.balance_before, movement.balance_after, movement.signed_quantity]).to eq([50, 45, -5])
      expect(movement.notes).to include("Recount")
      expect(movement.source_location).to eq(location)
      expect { post inventory_adjust_path, params: request_data.merge(quantity: 42) }.not_to change(StockMovement, :count)
      expect(stock_level.reload.current_quantity).to eq(45)
      expect(flash[:alert]).to include("refresh")
    end

    it "rejects missing, malformed, excessive and below-reservation counts" do
      stock_level.update!(reserved_quantity: 5)
      [nil, "", "not a number", "6.2", "-1", "4", "50000000000"].each do |quantity|
        post inventory_adjust_path, params: { product_id: product.id, location_id: location.id, quantity: quantity, reason: "Count" }
        expect(flash[:alert]).to be_present
        expect(stock_level.reload.current_quantity).to eq(50)
        expect(StockMovement.count).to eq(0)
      end
    end

    it "creates an adjustment movement when the quantity changes" do
      expect do
        post inventory_adjust_path, params: { product_id: product.id, location_id: location.id, quantity: 40, reason: "Damage" }
      end.to change(StockMovement, :count).by(1)

      expect(response).to redirect_to(inventory_path)
      expect(stock_level.reload.current_quantity).to eq(40)
    end

    it "does not create a movement when the quantity is unchanged" do
      expect do
        post inventory_adjust_path, params: { product_id: product.id, location_id: location.id, quantity: 50 }
      end.not_to change(StockMovement, :count)

      expect(response).to redirect_to(inventory_path)
      expect(stock_level.reload.current_quantity).to eq(50)
    end
  end
end
