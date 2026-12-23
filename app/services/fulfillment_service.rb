class FulfillmentService
  def initialize(order_item, actor:)
    @order_item = order_item
    @actor = actor
  end

  def transition_to!(status, tracking: {}, shipped_quantity: nil)
    OrderItem.transaction do
      order_item.order.lock!
      order_item.lock!
      status = status.to_s
      unless OrderItem::TRANSITIONS.fetch(order_item.fulfillment_status).include?(status)
        raise ArgumentError, "invalid fulfillment transition"
      end
      if status == "processing"
        confirm_order!(tracking)
      else
        order_item.assign_attributes(tracking)
        case status
        when "shipped" then ship!(shipped_quantity)
        when "cancelled" then cancel!
        else order_item.transition_to!(status)
        end
      end
      sync_order_status!
      order_item
    end
  end

  private

  attr_reader :order_item, :actor

  def confirm_order!(tracking)
    order = order_item.order
    items = order.order_items.where.not(fulfillment_status: "cancelled").order(:product_id, :id).lock.to_a
    unless %w[pending confirmed].include?(order.status) && items.all? { |line|
      line.supplier_id == order_item.supplier_id && line.account_id == order_item.account_id &&
        line.fulfillment_status == "pending" && !line.stock_confirmed_at
    }
      raise StockPosting::Invalid, "Confirm only a pending order belonging to one shop."
    end

    items.each do |line|
      StockPosting.new(product: line.product, actor: actor).confirm!(line)
      line.assign_attributes(tracking) if line.id == order_item.id
      line.stock_confirmed_at = Time.current
      line.transition_to!("processing")
    end
    order_item.reload
  end

  def ship!(quantity)
    total = quantity.nil? ? order_item.quantity : Integer(quantity.to_s, 10)
    unless total > order_item.shipped_quantity && total <= order_item.quantity
      raise StockPosting::Invalid, "Enter the new cumulative quantity shipped, up to the ordered quantity."
    end
    unless order_item.stock_confirmed_at
      raise StockPosting::Invalid, "Legacy orders must ship the whole line." if total != order_item.quantity

      StockPosting.new(product: order_item.product, actor: actor).ship!(order_item)
    end
    order_item.shipped_quantity = total
    if total == order_item.quantity
      order_item.transition_to!("shipped")
    else
      order_item.update!(fulfillment_status: "partially_fulfilled")
    end
  end

  def cancel!
    if order_item.stock_confirmed_at
      StockPosting.new(product: order_item.product, actor: actor).reverse_confirmation!(order_item)
    end
    order_item.cancelled_quantity = order_item.quantity - order_item.shipped_quantity
    order_item.transition_to!(order_item.shipped_quantity.positive? ? "shipped" : "cancelled")
  end

  def sync_order_status!
    order = order_item.order
    statuses = order.order_items.pluck(:fulfillment_status) - ["cancelled"]
    status = if statuses.empty?
      "cancelled"
    elsif statuses.all?("delivered")
      "delivered"
    elsif (statuses - %w[shipped delivered]).empty?
      "shipped"
    elsif statuses.intersect?(%w[shipped delivered partially_fulfilled])
      "partially_fulfilled"
    elsif statuses.all?("packed")
      "packed"
    elsif statuses.intersect?(%w[processing packed])
      "processing"
    else
      order.status
    end
    return if status == order.status

    order.update!(status: status)
    if status == "delivered"
      notify_customer!(order, "Order delivered", "Your order #{order.order_number} was delivered.")
      NotificationEmailJob.perform_later("OrderMailer", "delivered", order)
    elsif status == "shipped"
      notify_customer!(order, "Order shipped", "Your order #{order.order_number} has shipped.")
      NotificationEmailJob.perform_later("OrderMailer", "shipped", order)
    end
  end

  def notify_customer!(order, title, body)
    Notification.create!(user: order.user, event_type: "order.fulfillment", title: title, body: body)
  end
end
