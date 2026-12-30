module Merchant
  class DashboardController < BaseController
    def index
      membership = current_account_membership(current_merchant_account)
      if membership && !membership.role.in?(%w[owner admin manager])
        return redirect_to helpers.inventory_store_path, status: :see_other
      end
      @products = merchant_products.includes(:stock_levels)
      @product_count = @products.count
      @public_product_count = @products.publicly_listed.count
      @low_stock_products = low_stock_products
      @pending_items = OrderItem.where(supplier: merchant_suppliers, fulfillment_status: "pending")
      @pending_orders_count = @pending_items.distinct.count(:order_id)
      @pending_values = @pending_items.joins(:order).group("orders.currency").sum("order_items.total_amount")
      @pending_orders = Order.where(id: @pending_items.select(:order_id)).includes(:user).order(created_at: :desc).limit(5)
      @today_sales = SalesTransaction.where(store_sale_id: nil, product: merchant_products, location: Location.where(account: current_merchant_account), transaction_date: Time.current.all_day)
      @today_receipts = StoreSale.where(account: current_merchant_account, transaction_date: Time.current.all_day)
      @today_count = @today_sales.count + @today_receipts.count
      @today_value = @today_sales.where(total_amount: nil).exists? ? nil : @today_sales.sum(:total_amount) + @today_receipts.sum(:total_amount)
      @recent_activity = StockMovement.where(product: merchant_products).where(account_id: current_merchant_account&.id).includes(:product).order(movement_date: :desc, id: :desc).limit(5)
    end

    private

    def low_stock_products
      @products.select { |product| product.available_stock < product.reorder_point }
               .sort_by { |product| [product.available_stock, product.id] }
               .first(5)
    end
  end
end
