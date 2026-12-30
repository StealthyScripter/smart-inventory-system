module Merchant
  class AnalyticsController < BaseController
    before_action -> { require_merchant_permission(:manage_orders) }
    def index
      membership = current_account_membership(current_merchant_account)
      return head :forbidden unless membership&.role.in?(%w[owner admin manager]) || legacy_supplier_merchant?
      @summary = AnalyticsSummary.for_merchant(merchant_suppliers, currency: current_merchant_account&.currency || "USD")
      @overview = InventorySalesOverview.call(account: current_merchant_account, period: params[:period]) if current_merchant_account
      @till_counts = @overview[:counts].offset(([params[:page].to_i, 1].max - 1) * 25).limit(25) if @overview
      respond_to do |format|
        format.html
        format.csv { send_data AnalyticsCsvExport.call(@summary), filename: "merchant-analytics.csv", type: "text/csv" }
      end
    end
  end
end
