class PurchaseOrderReceiving
  def self.call(order, location:, actor:, quantities: nil, token: nil)
    order.with_lock do
      legacy_request = quantities.nil?
      return :duplicate if legacy_request && order.status == "received" && order.received_location_id == location.id
      raise StockPosting::Invalid, "Choose a location owned by this purchase's organization." unless location.account_id == order.account_id
      lines = order.purchase_order_items.includes(:product).order(:product_id).to_a
      raise StockPosting::Invalid, "Add purchase lines before ordering." if lines.empty?
      values = if legacy_request
        lines.to_h { |line| [line.id.to_s, line.outstanding_quantity.to_s] }
      else
        quantities
      end
      requested = values.to_h.filter_map do |id, value|
        count = Integer(value.to_s, 10)
        raise StockPosting::Invalid, "Enter nonnegative whole receipt quantities." if count.negative?
        [Integer(id.to_s, 10), count] if count.positive?
      end.sort
      raise StockPosting::Invalid, "Enter at least one received quantity." if requested.empty?
      token ||= order.receipt_token || SecureRandom.uuid
      raise StockPosting::Invalid, "Invalid receipt reference." unless token.to_s.match?(/\A[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\z/)
      fingerprint = Digest::SHA256.hexdigest([actor.id, location.id, requested].to_json)
      previous = order.purchase_receipts.find_by(submission_token: token)
      if previous
        raise StockPosting::Invalid, "This receipt reference was used with different details." unless previous.request_fingerprint == fingerprint
        return :duplicate
      end
      raise StockPosting::Invalid, "Only an ordered purchase can be received." unless order.status.in?(%w[ordered partially_received])
      by_id = lines.index_by(&:id)
      requested.each do |id, count|
        item = by_id[id]
        raise StockPosting::Invalid, "Receipt exceeds the outstanding purchase quantity." unless item && count <= item.outstanding_quantity
        raise StockPosting::Invalid, "Purchase ownership needs review." unless item.product.merchant_account&.id == order.account_id
      end
      Product.where(id: requested.map { |id, _| by_id.fetch(id).product_id }).order(:id).lock.load
      receipt = order.purchase_receipts.create!(account_id: order.account_id, location: location, user: actor,
        reference: "REC-#{SecureRandom.uuid}", submission_token: token, request_fingerprint: fingerprint, received_at: Time.current)
      requested.each do |id, count|
        item = by_id.fetch(id)
        receipt.purchase_receipt_lines.create!(purchase_order_item: item, quantity: count, unit_cost: item.unit_cost)
        StockPosting.new(product: item.product, actor: actor).purchase_receipt!(location: location, quantity: count,
          order: order, token: token, unit_cost: item.unit_cost)
      end
      complete = lines.all? { |line| line.outstanding_quantity.zero? }
      order.update!(status: complete ? "received" : "partially_received", received_location: location,
        received_at: Time.current, receipt_token: order.receipt_token || token)
      AuditLog.record!(actor: actor, auditable: order, action: "purchase_received", details: { location_id: location.id, receipt_id: receipt.id })
      complete ? :received : :partially_received
    end
  rescue ArgumentError, TypeError
    raise StockPosting::Invalid, "Enter valid whole receipt quantities."
  end
end
