class FulfillmentService
  def initialize(order_item, actor:)
    @order_item = order_item
    @actor = actor
  end

  def transition_to!(status, tracking: {})
    OrderItem.transaction do
      order_item.order.lock!
      order_item.lock!
      order_item.assign_attributes(tracking)
      order_item.transition_to!(status)
      StockPosting.new(product: order_item.product, actor: actor).ship!(order_item) if status.to_s == "shipped"
      sync_order_status!
      order_item
    end
  end

  private

  attr_reader :order_item, :actor

  def sync_order_status!
    order = order_item.order
    statuses = order.order_items.pluck(:fulfillment_status)

    if statuses.all?("delivered")
      order.update!(status: "delivered")
      notify_customer!(order, "Order delivered", "Your order #{order.order_number} was delivered.")
      NotificationEmailJob.perform_later("OrderMailer", "delivered", order)
    elsif statuses.all?("shipped") || statuses.include?("shipped")
      order.update!(status: "shipped")
      notify_customer!(order, "Order shipped", "Your order #{order.order_number} has shipped.")
      NotificationEmailJob.perform_later("OrderMailer", "shipped", order)
    elsif statuses.all?("packed")
      order.update!(status: "packed")
    elsif statuses.any?("processing")
      order.update!(status: "processing")
    end
  end

  def notify_customer!(order, title, body)
    Notification.create!(user: order.user, event_type: "order.fulfillment", title: title, body: body)
  end
end
