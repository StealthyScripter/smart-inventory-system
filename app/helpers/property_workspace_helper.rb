module PropertyWorkspaceHelper
  PROPERTY_LABELS = { "units" => "Units", "maintenance" => "Maintenance", "payments" => "Payments", "profile" => "Property profile" }.freeze
  UNIT_LABELS = { "tenants" => "Tenants", "lease" => "Lease", "payments" => "Payments", "maintenance" => "Maintenance", "condition" => "Condition records" }.freeze

  def manager_property_context
    return unless property_manager?
    return @manager_property_context if defined?(@manager_property_context)
    record = @workspace_property || (@record if @record.is_a?(Property)) || @record&.try(:property) || @lease&.property || @condition&.property || @charge&.property
    record ||= @request.property if @request.is_a?(MaintenanceRequest)
    id = record&.id || params[:context_property_id].presence || params[:property_id].presence
    @manager_property_context = id && Property.where(account: property_account).find(id)
  end

  def manager_workspace_level
    return @workspace_level if @workspace_level.in?(%w[property unit])
    return params[:workspace_level] if params[:workspace_level].in?(%w[property unit])
    @lease || @condition || @charge || @record.is_a?(Tenant) || @record.is_a?(RentEntry) ? "unit" : "property"
  end

  def manager_workspace_section
    return @section if @section.present?
    return "maintenance" if @request.is_a?(MaintenanceRequest)
    return "condition" if @condition
    return "lease" if @lease
    return "payments" if @charge || @record.is_a?(RentEntry)
    return "tenants" if @record.is_a?(Tenant)
    manager_workspace_level == "unit" ? "tenants" : "profile"
  end

  def manager_unit_context
    return @workspace_unit if @workspace_unit
    record = @record || @lease || @condition || @charge
    record ||= @request if @request.is_a?(MaintenanceRequest)
    return record.effective_property_unit if record&.persisted? && record.respond_to?(:effective_property_unit)
    return manager_property_context.property_units.find(params[:context_unit_id]) if manager_property_context && params[:context_unit_id].present?
    return record.property_unit if record&.respond_to?(:property_unit) && record.property_unit
    manager_property_context.default_rental_unit if manager_property_context&.property_units&.count == 1
  end

  def manager_context_options(level: manager_workspace_level)
    manager_property_context ? { manager_workspace: "1", workspace_level: level, context_property_id: manager_property_context.id, context_unit_id: manager_unit_context&.id } : {}
  end

  def property_unit_label(record)
    record.unit_number.presence || "Whole property"
  end

  def property_monthly_rent(record)
    return property_workspace_money(record.rental_amount) if record.is_a?(PropertyUnit) && record.rental_amount
    leases = record.property_leases.where(status: "active").limit(2).to_a
    return "Not recorded" if leases.empty?
    return "Multiple active leases" if leases.size > 1
    property_workspace_money(leases.first.monthly_rent, leases.first.currency)
  end

  def property_workspace_money(value, code = property_account.currency)
    value.nil? ? "Not recorded" : number_to_currency(value, unit: "#{code} ", precision: 2)
  end

  def property_status_badge(status)
    style = if status.in?(%w[occupied paid resolved closed active good])
      "green"
    elsif status.in?(%w[submitted overdue])
      "red"
    elsif status.in?(%w[acknowledged in_progress partially_paid pending])
      "amber"
    else "neutral"
    end
    content_tag(:span, status == "submitted" ? "New" : status.humanize, class: "property-status #{style}")
  end

  def property_workspace_path_for(section, level: manager_workspace_level, **options)
    route = level == "unit" ? :property_unit_workspace_path : :property_project_path
    level == "unit" && manager_unit_context ? property_rental_unit_path(manager_property_context, unit_id: manager_unit_context.id, section: section, **options) : public_send(route, manager_property_context, section: section, **options)
  end
end
