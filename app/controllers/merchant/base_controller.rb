module Merchant
  class BaseController < ApplicationController
    layout -> { inventory_modal_request? ? "inventory_modal" : "inventory_business" }
    before_action :require_merchant_access
    before_action -> { session[:inventory_workspace] = "operations" }
    around_action :inventory_business_time
    helper_method :merchant_suppliers, :merchant_products

    private

    def inventory_business_time(&block)
      Time.use_zone(InventorySalesOverview.zone, &block)
    end

    def require_merchant_access
      return if current_merchant_account&.active? && merchant_suppliers.exists?
      return if legacy_supplier_merchant?
      return redirect_to merchant_accounts_path if request.get? && merchant_memberships.any?

      render plain: "You don't have permission to access the merchant portal.", status: :forbidden
    end

    def merchant_suppliers
      @merchant_suppliers ||= merchant_compatible_suppliers.order(:name)
    end

    def merchant_products
      @merchant_products ||= begin
        supplier_products = Product.owned_by_suppliers(merchant_suppliers.select(:id))
        if current_merchant_account
          Product.where(account: current_merchant_account).or(supplier_products)
        else
          supplier_products
        end
      end
    end

    def merchant_stock_levels
      levels = StockLevel.joins(:product, :location)
                .includes(:product, :location)
                .merge(merchant_products)
                .order("products.name ASC, locations.name ASC")
      if current_merchant_account
        owned = levels.where(locations: { account_id: current_merchant_account.id }, stock_levels: { account_id: [nil, current_merchant_account.id] })
        legacy = levels.where(products: { account_id: nil }, locations: { account_id: nil }, stock_levels: { account_id: [nil, current_merchant_account.id] })
        levels = owned.or(legacy)
      end
      levels
    end
  end
end
