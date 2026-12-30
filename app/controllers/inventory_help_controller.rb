class InventoryHelpController < ApplicationController
  skip_before_action :require_login
  layout -> { helpers.merchant_workspace_navigation? ? "inventory_business" : "inventory_marketplace" }
  def show
  end
end
