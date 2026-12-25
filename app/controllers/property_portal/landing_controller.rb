module PropertyPortal
  class LandingController < ApplicationController
    include PropertyAccess
    skip_before_action :require_login
    layout "property_public"
    before_action :property_product_allowed
    def index
    end
  end
end
