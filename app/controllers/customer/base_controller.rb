module Customer
  class BaseController < ApplicationController
    layout "inventory_marketplace"
    before_action :require_customer_access
    before_action -> { session[:inventory_workspace] = "shopping" }

    private

    def require_customer_access
      return if customer?

      render plain: "You don't have permission to access customer orders.", status: :forbidden
    end
  end
end
