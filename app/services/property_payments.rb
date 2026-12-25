class PropertyPayments
  class Invalid < StandardError; end
  def self.money(value)
    text = value.to_s
    raise Invalid, "Use a nonnegative amount with at most two decimal places" unless text.match?(/\A\d{1,10}(?:\.\d{1,2})?\z/)
    BigDecimal(text)
  end
  def self.receipt!(charge, actor:, attributes:)
    raise Invalid, "An authorized Property Manager is required" unless actor && charge.account.active? && PropertyMembership.active.exists?(account_id: charge.account_id, user_id: actor.id)
    data = attributes.to_h.symbolize_keys
    amount = money(data[:amount])
    raise Invalid, "Receipt amount must be positive" unless amount.positive?
    date = Date.iso8601(data[:received_on].to_s)
    raise Invalid, "A submission token and reason are required" if data[:submission_token].blank? || data[:reason].to_s.strip.length < 5
    charge.with_lock do
      existing = PropertyPaymentEvent.find_by(account: charge.account, submission_token: data[:submission_token])
      if existing
        same = existing.rent_entry_id == charge.id && existing.event_type == "receipt" && existing.amount == amount && existing.received_on == date && existing.payment_method.to_s == data[:payment_method].to_s && existing.reference.to_s == data[:reference].to_s && existing.reason == data[:reason]
        raise Invalid, "Submission token was reused with different details" unless same
        return existing
      end
      history_total = PropertyPaymentEvent.where(rent_entry: charge).sum(:amount)
      raise Invalid, "Review inconsistent historical totals before recording another receipt" unless history_total == charge.amount_paid
      raise Invalid, "Receipt exceeds the outstanding amount" if amount > charge.balance
      charge.update!(amount_paid: charge.amount_paid + amount, property_recorder: actor, received_on: date,
        receipt_reason: data[:reason], payment_method: data[:payment_method], reference: data[:reference],
        submission_token: data[:submission_token], posting_type: "receipt")
      event = PropertyPaymentEvent.find_by!(account: charge.account, submission_token: data[:submission_token])
      AuditLog.record!(actor: actor, auditable: event, action: "property_receipt_recorded", details: { charge_id: charge.id })
      event
    end
  rescue Date::Error
    raise Invalid, "Enter a valid receipt date"
  end
end
