class InventorySalesOverview
  def self.zone
    Time.find_zone!(ENV.fetch("INVENTORY_TIME_ZONE", "Africa/Nairobi"))
  end

  def self.call(account:, period:, now: Time.current)
    local = now.in_time_zone(zone)
    start = case period
    when "week" then local.beginning_of_week
    when "month" then local.beginning_of_month
    else local.beginning_of_day
    end
    finish = local.end_of_day
    receipts = StoreSale.where(account: account, transaction_date: start..finish)
    products = Product.where(account: account)
    if account.merchant_profile&.supplier_id
      products = products.or(Product.where(supplier_id: account.merchant_profile.supplier_id, account_id: [nil, account.id]))
    end
    standalone = SalesTransaction.where(store_sale_id: nil, product: products, location: Location.where(account: account), transaction_date: start..finish)
    payments = InventorySalePayment.where(store_sale: receipts)
    cash = payments.where(payment_method: "cash")
    counts = InventoryTillCount.where(account: account, counted_at: start..finish)
    {
      start: start, finish: finish, receipts: receipts, total: receipts.sum(:total_amount) + standalone.sum(:total_amount), receipt_count: receipts.count + standalone.count,
      expenses: BusinessExpense.where(account: account, expense_date: start.to_date..finish.to_date).sum(:amount),
      cash_sales: cash.sum(:amount), card_sales: payments.where(payment_method: "card").sum(:amount),
      mobile_money_sales: payments.where(payment_method: "mobile_money").sum(:amount),
      cash_tendered: cash.sum(:tendered), change_given: cash.sum(:change_given),
      unknown_payment: receipts.where.not(id: payments.select(:store_sale_id)).sum(:total_amount) + standalone.sum(:total_amount),
      closed_sessions: counts.count, expected_cash: counts.sum(:expected_cash), counted_cash: counts.sum(:counted_cash), variance: counts.sum(:variance), counts: counts.includes(:location, :user, :inventory_till_session).order(counted_at: :desc),
      open_sessions: InventoryTillSession.open_sessions.where(account: account).includes(:location, :user).order(opened_at: :desc),
      trend: (start.to_date..finish.to_date).map { |date| [date, receipts.where(transaction_date: zone.local(date.year, date.month, date.day).all_day).sum(:total_amount) + standalone.where(transaction_date: zone.local(date.year, date.month, date.day).all_day).sum(:total_amount)] },
      marketplace_delivered: OrderItem.where(account_id: account.id, fulfillment_status: "delivered", delivered_at: start..finish).sum(:total_amount)
    }
  end
end
