module PropertyPortal
  class BaseController < ApplicationController
    include PropertyAccess
    layout "property"
    before_action :property_product_allowed
    before_action :require_property_access
    before_action :validate_manager_context
  end
end
