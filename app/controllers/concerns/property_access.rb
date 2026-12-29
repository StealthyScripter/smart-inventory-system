module PropertyAccess
  extend ActiveSupport::Concern
  include ApplicationLocalTime
  included do
    helper_method :property_account, :property_tenant, :property_manager?, :property_workspaces
  end
  private
  def property_workspaces
    managers = current_user.property_memberships.active.joins(:account).merge(Account.active).includes(:account).map { |grant| ["manager", grant] }
    tenants = current_user.tenant_accesses.active.joins(:account).merge(Account.active).includes(:account, tenant: :property).map { |grant| ["tenant", grant] }
    options = managers + tenants
    bound_account = request.env["smart_suite.website"]&.[]("account_id")
    return options unless bound_account
    bound_property = request.env["smart_suite.website"]["property_id"]
    options.select do |kind, grant|
      grant.account_id == bound_account && (kind == "manager" || !bound_property || grant.tenant.property_id == bound_property)
    end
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
  def validate_manager_context
    if property_manager? && params[:context_property_id].present?
      property = Property.where(account: property_account).find(params[:context_property_id])
      property.property_units.find(params[:context_unit_id]) if params[:context_unit_id].present?
    end
  end

  def manager_workspace_destination(record, section:, fallback:)
    return fallback unless property_manager? && params[:manager_workspace] == "1"
    property = record.is_a?(Property) ? record : record.try(:property)
    return fallback unless property && property.account_id == property_account.id
    if params[:workspace_level] == "property" && %w[profile units maintenance payments].include?(section)
      property_project_path(property, section: section)
    else
      section = "tenants" unless %w[tenants condition lease payments maintenance].include?(section)
      record.respond_to?(:effective_property_unit) && (property.property_units.count > 1 || params[:context_unit_id].present?) ? property_rental_unit_path(property, unit_id: record.effective_property_unit.id, section: section) : property_unit_workspace_path(property, section: section)
    end
  end

  def manager_record_context_options(record)
    return {} unless property_manager? && params[:manager_workspace] == "1"
    property = record.is_a?(Property) ? record : record.try(:property)
    return {} unless property && property.account_id == property_account.id
    { manager_workspace: "1", workspace_level: params[:workspace_level] == "unit" ? "unit" : "property", context_property_id: property.id, context_unit_id: (record.effective_property_unit.id if record.respond_to?(:effective_property_unit)) }
  end
end
