module Merchant
  class AnalyticsController < BaseController
    before_action -> { require_merchant_permission(:manage_orders) }
    def index
      @summary = AnalyticsSummary.for_merchant(merchant_suppliers, currency: current_merchant_account&.currency || "USD")
      respond_to do |format|
        format.html
        format.csv { send_data AnalyticsCsvExport.call(@summary), filename: "merchant-analytics.csv", type: "text/csv" }
      end
    end
  end
end
