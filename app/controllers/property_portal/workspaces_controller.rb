module PropertyPortal
  class WorkspacesController < BaseController
    skip_before_action :require_property_access
    layout "property_public"
    before_action do
      redirect_to "/property/sign_in" unless session[:property_session_version] == current_user.property_session_version
    end
    def show
      @options = property_workspaces
    end
    def update
      kind, grant = property_workspaces.find { |key, item| key == params[:kind] && item.id.to_s == params[:grant_id] }
      return head :forbidden unless grant
      session[:property_workspace_kind] = kind
      session[:property_workspace_id] = grant.id
      redirect_to "/property", status: :see_other
    end
  end
end
