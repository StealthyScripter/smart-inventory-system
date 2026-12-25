module PropertyAccess
  extend ActiveSupport::Concern
  included do
    helper_method :property_account, :property_tenant, :property_manager?, :property_workspaces
  end
  private
  def property_workspaces
    managers = current_user.property_memberships.active.joins(:account).merge(Account.active).includes(:account).map { |grant| ["manager", grant] }
    tenants = current_user.tenant_accesses.active.joins(:account).merge(Account.active).includes(:account, tenant: :property).map { |grant| ["tenant", grant] }
    managers + tenants
  end
  def property_workspace
    @property_workspace ||= begin
      options = property_workspaces
      if session[:property_workspace_kind].nil? && options.one?
        session[:property_workspace_kind], grant = options.first
        session[:property_workspace_id] = grant.id
      end
      options.find { |kind, grant| kind == session[:property_workspace_kind] && grant.id == session[:property_workspace_id] }
    end
  end
  def property_manager?
    property_workspace&.first == "manager"
  end
  def property_account
    property_workspace&.last&.account
  end
  def property_tenant
    property_workspace.last.tenant unless property_manager?
  end
  def property_product_allowed
    response.headers["Cache-Control"] = "no-store"
    response.headers["Referrer-Policy"] = "same-origin"
    head :not_found if ENV["APP_PRODUCT"].present? && ENV["APP_PRODUCT"] != "property"
  end
  def require_property_access
    return redirect_to "/property/sign_in" unless session[:property_session_version] == current_user.property_session_version
    if session[:property_workspace_kind].nil? && property_workspaces.many?
      return redirect_to "/property/workspace"
    end
    head :forbidden unless property_workspace
  end
  def require_property_manager
    head :forbidden unless property_manager?
  end
  def require_login
    redirect_to "/property/sign_in" unless logged_in?
  end
end
