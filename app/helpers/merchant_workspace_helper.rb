module MerchantWorkspaceHelper
  def merchant_workspace_navigation?
    merchant_navigation?
  end

  def inventory_cashier?
    current_account_membership(current_merchant_account)&.role == "cashier"
  end

  def inventory_employee?
    current_account_membership(current_merchant_account)&.role == "employee"
  end

  def inventory_manager?
    current_account_membership(current_merchant_account)&.role.in?(%w[owner admin manager]) || legacy_supplier_merchant?
  end

  def inventory_pos_access?
    current_merchant_account.present? && (can_manage_merchant?(:operate_pos) || (can_manage_merchant?(:manage_orders) && can_manage_merchant?(:adjust_stock)))
  end

  def inventory_store_path
    return merchant_sales_path if inventory_pos_access?
    return merchant_products_path if can_manage_merchant?(:manage_catalog)
    return merchant_inventory_path if can_manage_merchant?(:view_inventory)
    return merchant_orders_path if can_manage_merchant?(:view_orders)
    return merchant_service_bookings_path if can_manage_merchant?(:manage_bookings)
    merchant_profile_path
  end

  def merchant_workspace_group
    path = request.path
    return "Analytics" if path.start_with?("/merchant/analytics")
    return "Profile" if path == inventory_help_path
    return "Profile" if path.start_with?("/merchant/profile", "/merchant/members", "/merchant/account_settings", "/merchant/shops", "/locations")
    return "Contacts" if path.start_with?("/merchant/contacts")
    return "Messages" if path.start_with?("/merchant/conversations", "/conversations", "/notifications")
    return "Transactions" if path.start_with?("/merchant/orders", "/merchant/purchase_orders", "/merchant/expenses") || (path.start_with?("/merchant/sales/") || (path == "/merchant/sales" && params[:view] == "completed"))
    return "MyStore" if path.start_with?("/merchant/tills")
    return "MyStore" if path.start_with?("/merchant/products", "/merchant/inventory", "/merchant/stock_counts", "/merchant/sales")
    "Dashboard"
  end

  def merchant_workspace_tabs
    case merchant_workspace_group
    when "MyStore"
      tabs = [(["POS", merchant_sales_path] if inventory_pos_access?), (["Products", merchant_products_path] if can_manage_merchant?(:manage_catalog)), (["Inventory", merchant_inventory_path] if can_manage_merchant?(:view_inventory))].compact
      return [["Services", merchant_services_path], ["Bookings", merchant_service_bookings_path]] if tabs.empty? && can_manage_merchant?(:manage_services)
      tabs
    when "Transactions"
      return [["Customer orders", merchant_orders_path]] if inventory_employee?
      [["Completed sales", merchant_sales_path(view: "completed")], ["Store orders", merchant_purchase_orders_path], ["Customer orders", merchant_orders_path], ["Expenses", merchant_expenses_path]]
    when "Contacts"
      [["Suppliers", merchant_contacts_path(kind: "suppliers")], ["Customers", merchant_contacts_path(kind: "customers")]]
    when "Messages"
      [["Inbox", merchant_conversations_path], ["Notifications", notifications_path]]
    when "Analytics"
      [["Sales overview", merchant_analytics_path], ["Till reconciliation", merchant_analytics_path(tab: "tills")]]
    when "Profile"
      [["Personal information", merchant_profile_path],
       (["Business information", merchant_profile_path(tab: "business")] if inventory_manager?),
       (["Team", merchant_members_path] if current_merchant_account&.enterprise_merchant? && can_manage_merchant?(:manage_members)),
       (["Locations", locations_path] if can_manage_merchant?(:manage_locations)),
       (["Settings", edit_merchant_account_settings_path] if current_merchant_account&.enterprise_merchant? && can_manage_merchant?(:manage_account_settings)),
       ["Help", inventory_help_path], ["Sign out", logout_path]].compact
    else []
    end
  end

  def merchant_workspace_profile_path
    supplier = controller.send(:merchant_compatible_suppliers).first
    can_manage_merchant?(:manage_account_settings) && supplier ? edit_merchant_shop_path(supplier) : merchant_profile_path
  end

  def merchant_workspace_tab_active?(path)
    target = URI.parse(path)
    return false unless request.path == target.path || request.path.start_with?("#{target.path}/")
    query = Rack::Utils.parse_nested_query(target.query)
    return params[:tab].to_s == query["tab"].to_s if target.path.in?([merchant_analytics_path, merchant_profile_path])
    return (params[:view] == "completed") == (query["view"] == "completed") if target.path == merchant_sales_path
    return params.fetch(:kind, "suppliers") == query["kind"] if target.path == merchant_contacts_path
    true
  end

  def merchant_table_pages(records)
    page = [params[:page].to_i, 1].max
    content_tag(:nav, class: "merchant-pagination", aria: { label: "Table pages" }) do
      safe_join([
        (link_to("Previous", url_for(request.query_parameters.merge(page: page - 1))) if page > 1),
        content_tag(:span, "Page #{page}"),
        (link_to("Next", url_for(request.query_parameters.merge(page: page + 1))) if records.size == 25)
      ].compact, " ")
    end
  end
end
