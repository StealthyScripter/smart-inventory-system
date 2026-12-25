class PurchaseOrderReceiving
  def self.call(order, location:, actor:)
    order.with_lock do
      return :duplicate if order.status == "received" && order.received_location_id == location.id
      raise StockPosting::Invalid, "Only an ordered purchase can be received." unless order.status == "ordered"
      raise StockPosting::Invalid, "Choose a location owned by this purchase's organization." unless location.account_id == order.account_id
      raise StockPosting::Invalid, "Add purchase lines before ordering." unless order.purchase_order_items.exists?
      token = order.receipt_token || SecureRandom.uuid
      lines = order.purchase_order_items.includes(:product).order(:product_id).to_a
      lines.group_by(&:product_id).each_value do |group|
        item = group.first
        raise StockPosting::Invalid, "Purchase ownership needs review." unless item.product.merchant_account&.id == order.account_id
        posting = StockPosting.new(product: item.product, actor: actor)
        posting.purchase_receipt!(location: location, quantity: group.sum(&:quantity), order: order, token: token)
      end
      order.update!(status: "received", received_location: location, received_at: Time.current, receipt_token: token)
      AuditLog.record!(actor: actor, auditable: order, action: "purchase_received", details: { location_id: location.id })
      :received
    end
  end
end
