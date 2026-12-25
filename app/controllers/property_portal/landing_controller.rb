module PropertyPortal
  class LandingController < ApplicationController
    include PropertyAccess
    skip_before_action :require_login
    layout "property_public"
    before_action :property_product_allowed
    def index
      redirect_to "/property" if request.path == "/" && logged_in? && session[:property_session_version] == current_user.property_session_version && property_workspaces.any?
    end
  end
end
