module MerchantWorkspaceHelper
  def merchant_workspace_navigation?
    merchant_navigation? && (current_account_membership(current_merchant_account)&.role.in?(%w[owner admin manager]) || legacy_supplier_merchant?)
  end

  def merchant_workspace_group
    path = request.path
    return "Profile" if path.start_with?("/merchant/profile", "/merchant/members", "/merchant/account_settings", "/merchant/shops", "/locations")
    return "Contacts" if path.start_with?("/merchant/contacts")
    return "Messages" if path.start_with?("/merchant/conversations", "/conversations", "/notifications")
    return "Transactions" if path.start_with?("/merchant/orders", "/merchant/purchase_orders", "/merchant/expenses") || (path.start_with?("/merchant/sales/") || (path == "/merchant/sales" && params[:view] == "completed"))
    return "MyStore" if path.start_with?("/merchant/products", "/merchant/inventory", "/merchant/stock_counts", "/merchant/sales")
    "Dashboard"
  end

  def merchant_workspace_tabs
    case merchant_workspace_group
    when "MyStore"
      [["POS", merchant_sales_path], ["Products", merchant_products_path], ["Inventory", merchant_inventory_path]]
    when "Transactions"
      [["Completed sales", merchant_sales_path(view: "completed")], ["Store orders", merchant_purchase_orders_path], ["Customer orders", merchant_orders_path], ["Expenses", merchant_expenses_path]]
    when "Contacts"
      [["Suppliers", merchant_contacts_path(kind: "suppliers")], ["Customers", merchant_contacts_path(kind: "customers")]]
    when "Messages"
      [["Inbox", merchant_conversations_path], ["Notifications", notifications_path]]
    when "Profile"
      return [] if request.path == merchant_profile_path
      [["Edit company profile", merchant_workspace_profile_path],
       ["Team", (merchant_members_path if current_merchant_account&.enterprise_merchant? && can_manage_merchant?(:manage_members))],
       ["Locations", (locations_path if can_manage_locations?)],
       ["Settings", (edit_merchant_account_settings_path if current_merchant_account&.enterprise_merchant? && can_manage_merchant?(:manage_account_settings))],
       ["Help", nil], ["Contact us", nil], ["Sign out", logout_path]]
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
