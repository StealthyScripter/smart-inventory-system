class CheckoutService
  def initialize(cart)
    @cart = cart
  end

  def create_order!
    cart.with_lock do
      items = cart.cart_items.includes(product: [:marketplace_listing, :supplier]).to_a
      raise ActiveRecord::RecordInvalid, cart unless cart.status == "active" && items.any?
      raise ActiveRecord::RecordInvalid, cart unless items.map { |item| item.product.supplier_id }.uniq.size == 1
      raise ActiveRecord::RecordInvalid, cart unless items.all? { |item| item.product.supplier_id && item.unit_price }
      # Stock is still deducted at merchant confirmation, never at checkout.
      # Lock in ID order to share StockPosting's ordering and reject known shortages.
      items.map(&:product).sort_by(&:id).each(&:lock!)
      raise ActiveRecord::RecordInvalid, cart unless items.all? { |item| item.product.orderable_quantity?(item.quantity) }
      currencies = items.map { |item| item.product.currency }.uniq
      raise ActiveRecord::RecordInvalid, cart unless currencies.one?
      visible = Product.publicly_listed.where(id: items.map(&:product_id))
      raise ActiveRecord::RecordInvalid, cart unless visible.count == items.size

      order = Order.create!(
        user: cart.user,
        customer_account: cart.customer_account,
        status: "pending",
        currency: currencies.first,
        total_amount: items.sum(&:total_amount),
        submitted_at: Time.current
      )

      items.each do |item|
        order.order_items.create!(
          product: item.product,
          supplier: item.product.supplier,
          account: item.product.merchant_account,
          quantity: item.quantity,
          unit_price: item.unit_price,
          total_amount: item.total_amount
        )
      end

      cart.update!(status: "checked_out")
      order
    end
  end

  private

  attr_reader :cart
end
