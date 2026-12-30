class StoreSalePosting
  def self.call(account:, actor:, location:, token:, items:, customer: nil, customer_name: nil)
    membership = AccountMembership.active.find_by(account: account, user: actor)
    unless account.active? && ((membership&.has_permission?(:manage_orders) && membership.has_permission?(:adjust_stock)) || membership&.has_permission?(:operate_pos))
      raise StockPosting::Invalid, "Sale permission required"
    end
    raise StockPosting::Invalid, "Choose a business location" unless location.account_id == account.id
    if customer && (customer.account_id != account.id || customer.archived_at)
      raise StockPosting::Invalid, "Choose an active business customer"
    end
    raise StockPosting::Invalid, "Invalid submission reference" unless token.to_s.match?(/\A[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\z/)
    unless items.is_a?(Array) && items.all? { |line| line.respond_to?(:fetch) }
      raise StockPosting::Invalid, "Choose valid product lines"
    end
    lines = items.map do |line|
      [Integer(line.fetch(:product_id).to_s, 10), Integer(line.fetch(:quantity).to_s, 10)]
    end.sort
    unless lines.any? && lines.size <= 100 && lines.map(&:first).uniq.size == lines.size && lines.all? { |id, quantity| id.positive? && quantity.between?(1, 2_147_483_647) }
      raise StockPosting::Invalid, "Choose distinct products and positive whole quantities"
    end
    fingerprint = Digest::SHA256.hexdigest([actor.id, location.id, customer&.id, customer_name.to_s.strip, lines].to_json)
    account.with_lock do
      previous = StoreSale.find_by(account: account, submission_token: token)
      if previous
        raise StockPosting::Invalid, "This reference was used for a different sale" unless previous.request_fingerprint == fingerprint
        return previous
      end
      products = Product.where(account: account, id: lines.map(&:first)).order(:id).lock.to_a.index_by(&:id)
      raise StockPosting::Invalid, "Products must belong to the business" unless products.size == lines.size
      total = lines.sum do |id, quantity|
        product = products.fetch(id)
        level = product.stock_levels.where(account: account, location: location).lock.first
        raise StockPosting::Invalid, "Insufficient available stock for #{product.name}" unless level && level.available_quantity >= quantity
        raise StockPosting::Invalid, "Set a price for #{product.name}" unless product.selling_price
        product.selling_price * quantity
      end
      sale = StoreSale.create!(account: account, user: actor, location: location, merchant_customer: customer,
        customer_name: customer&.name || customer_name.to_s.strip.presence, reference: "SALE-#{SecureRandom.uuid}", submission_token: token,
        request_fingerprint: fingerprint, currency: account.currency, total_amount: total, transaction_date: Time.current)
      lines.each do |id, quantity|
        StockPosting.new(product: products.fetch(id), actor: actor).sell!(location: location, quantity: quantity,
          token: token, customer: sale.customer_name, sale: sale)
      end
      AuditLog.record!(actor: actor, auditable: sale, action: "store_sale_completed", details: { total: sale.total_amount, lines: sale.sales_transactions.ids })
      sale
    end
  rescue ArgumentError, TypeError, KeyError
    raise StockPosting::Invalid, "Enter valid products and whole quantities"
  end
end
