module Merchant
  class OrdersController < BaseController
    before_action -> { require_merchant_permission(:view_orders) }, only: [:index]
    before_action -> { require_merchant_permission(:fulfill_orders) }, only: [:update]

    def index
      scope = merchant_order_items.includes(:product, :supplier, order: :user)
      scope = scope.where(fulfillment_status: params[:status]) if OrderItem::FULFILLMENT_STATUSES.include?(params[:status])
      @order_items = scope.order(created_at: :desc, id: :desc).offset(([params[:page].to_i, 1].max - 1) * 25).limit(25)
    end

    def update
      order_item = merchant_order_items.find(params[:id])
      FulfillmentService.new(order_item, actor: current_user).transition_to!(
        params[:fulfillment_status], tracking: tracking_params, shipped_quantity: params[:shipped_quantity]
      )

      redirect_to merchant_orders_path, notice: "Order item was updated."
    rescue StockPosting::Invalid => error
      redirect_to merchant_orders_path, alert: error.message.presence || "Check stock availability."
    rescue ArgumentError, ActiveRecord::RecordInvalid
      redirect_to merchant_orders_path, alert: "Order item could not be updated."
    end

    private

    def merchant_order_items
      supplier_items = OrderItem.where(supplier: merchant_suppliers)
      scoped_items =
        if current_merchant_account
          OrderItem.where(account: current_merchant_account).or(supplier_items)
        else
          supplier_items
        end

      scoped_items.includes(:product, :supplier, order: :user)
    end

    def tracking_params
      params.permit(:tracking_carrier, :tracking_number, :merchant_notes)
    end
  end
end
