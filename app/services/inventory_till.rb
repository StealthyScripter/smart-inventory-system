class InventoryTill
  def self.money(value)
    raise StockPosting::Invalid, "Enter an amount with at most two decimal places" unless value.to_s.match?(/\A\d{1,8}(?:\.\d{1,2})?\z/)
    BigDecimal(value.to_s)
  end

  def self.authorize!(account, actor)
    membership = AccountMembership.uncached { AccountMembership.active.find_by(account: account, user: actor) }
    unless account.active? && (membership&.has_permission?(:operate_pos) ||
        (membership&.has_permission?(:manage_orders) && membership.has_permission?(:adjust_stock)))
      raise StockPosting::Invalid, "POS permission required"
    end
  end

  def self.token!(token)
    raise StockPosting::Invalid, "Invalid submission reference" unless token.to_s.match?(/\A[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\z/)
  end

  def self.id!(value)
    raise StockPosting::Invalid, "Choose a valid register" unless value.to_s.match?(/\A[1-9]\d*\z/)
    Integer(value.to_s, 10)
  end

  def self.open!(account:, actor:, location:, opening_float:, token:)
    authorize!(account, actor)
    token!(token)
    amount = money(opening_float)
    raise StockPosting::Invalid, "Choose a business register" unless location.account_id == account.id
    account.with_lock do
      authorize!(account, actor)
      previous = InventoryTillSession.find_by(account: account, submission_token: token)
      if previous
        raise StockPosting::Invalid, "This reference was used for a different opening" unless previous.user_id == actor.id && previous.location_id == location.id && previous.opening_float == amount
        return previous
      end
      raise StockPosting::Invalid, "This register already has an open session" if InventoryTillSession.open_sessions.where(account: account, location: location).exists?
      session = InventoryTillSession.create!(account: account, user: actor, location: location, opening_float: amount, opened_at: Time.current, submission_token: token)
      AuditLog.record!(actor: actor, auditable: session, action: "inventory_till_opened", details: { opening_float: amount })
      session
    end
  end

  def self.close!(account:, actor:, session_id:, token:, counted_cash:, cash_added:, cash_removed:, notes:)
    authorize!(account, actor)
    token!(token)
    values = [counted_cash, cash_added, cash_removed].map { |value| money(value) }
    account.with_lock do
      authorize!(account, actor)
      session = InventoryTillSession.where(account: account, user: actor).find(id!(session_id))
      previous = InventoryTillCount.find_by(inventory_till_session: session)
      if previous
        raise StockPosting::Invalid, "This session already has a completed count" unless previous.submission_token == token &&
          [previous.counted_cash, previous.cash_added, previous.cash_removed, previous.notes.to_s] == [*values, notes.to_s.strip]
        return previous
      end
      net = session.net_cash_sales
      expected = session.opening_float + net + values[1] - values[2]
      raise StockPosting::Invalid, "Cash removed exceeds the available drawer" if expected.negative?
      raise StockPosting::Invalid, "Explain cash additions or removals" if (values[1].positive? || values[2].positive?) && notes.to_s.strip.blank?
      count = InventoryTillCount.create!(account: account, location: session.location, user: actor, inventory_till_session: session,
        counted_cash: values[0], cash_added: values[1], cash_removed: values[2], net_cash_sales: net,
        expected_cash: expected, variance: values[0] - expected, notes: notes.to_s.strip, counted_at: Time.current, submission_token: token)
      AuditLog.record!(actor: actor, auditable: count, action: "inventory_till_counted", details: { variance: count.variance, expected_cash: expected })
      count
    end
  end
end
