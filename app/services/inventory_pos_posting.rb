class InventoryPosPosting
  def self.call(account:, actor:, location:, token:, items:, session_id:, payment_method:, tendered:, **customer)
    InventoryTill.authorize!(account, actor)
    InventoryTill.token!(token)
    raise StockPosting::Invalid, "Choose a supported payment method" unless InventorySalePayment::METHODS.include?(payment_method)
    received = InventoryTill.money(tendered)
    fingerprint = Digest::SHA256.hexdigest([session_id.to_s, payment_method, received.to_s("F")].to_json)
    account.with_lock do
      InventoryTill.authorize!(account, actor)
      session = InventoryTillSession.where(account: account, user: actor, location: location).find(InventoryTill.id!(session_id))
      existing_sale = StoreSale.find_by(account: account, submission_token: token)
      previous = InventorySalePayment.find_by(store_sale: existing_sale) if existing_sale
      raise StockPosting::Invalid, "Historical receipts cannot acquire new tender details" if existing_sale && !previous
      if previous
        raise StockPosting::Invalid, "This reference was used for different payment details" unless previous.request_fingerprint == fingerprint
      elsif InventoryTillCount.exists?(inventory_till_session: session)
        raise StockPosting::Invalid, "This register session has closed"
      end
      sale = StoreSalePosting.call(account: account, actor: actor, location: location, token: token, items: items, **customer)
      return sale if previous
      change = received - sale.total_amount
      raise StockPosting::Invalid, "Payment received is less than the sale total" if change.negative?
      raise StockPosting::Invalid, "Non-cash payment must match the sale total" if payment_method != "cash" && !change.zero?
      payment = InventorySalePayment.create!(account: account, user: actor, location: location, store_sale: sale, inventory_till_session: session,
        payment_method: payment_method, amount: sale.total_amount, tendered: received, change_given: change, request_fingerprint: fingerprint)
      AuditLog.record!(actor: actor, auditable: payment, action: "inventory_payment_recorded", details: { method: payment_method, amount: sale.total_amount })
      sale
    end
  end
end
