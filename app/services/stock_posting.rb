class StockPosting
  class Invalid < StandardError; end

  def initialize(product:, actor:)
    @product = product
    @actor = actor
  end

  def adjust!(location:, quantity:, expected: nil, reason: nil)
    target = count(quantity)
    product.with_lock do
      level = product.stock_levels.lock.find_or_initialize_by(location: location)
      current = level.current_quantity
      if !expected.nil? && count(expected) != current
        raise Invalid, "The count has changed. Please refresh and check the stock again."
      end

      note = reason.to_s.strip.presence || "Stock count"
      post!(level, target, movement_type: "adjustment", notes: "#{note}: #{current} to #{target}")
    end
  end

  def ship!(item)
    product.with_lock do
      raise Invalid if item.product_id != product.id || item.supplier_id != product.supplier_id
      raise Invalid if item.account_id && item.account_id != account_id

      level = product.stock_levels.joins(:location)
        .where(account_id: [nil, account_id], locations: { account_id: [nil, account_id] })
        .where("current_quantity - reserved_quantity >= ?", item.quantity)
        .order(Arel.sql("current_quantity - reserved_quantity DESC"), :id)
        .lock.first
      raise Invalid, "No location has enough available units." unless level

      post!(level, level.current_quantity - item.quantity, movement_type: "sale",
        reference: item.order, operation_key: "shipment:#{item.id}",
        notes: "Marketplace order #{item.order.order_number} shipped")
    end
  end

  private

  attr_reader :product, :actor

  def account_id
    product.merchant_account&.id
  end

  def count(value)
    text = value.to_s.strip
    unless text.match?(/\A[0-9]{1,10}\z/) && text.to_i <= 2_147_483_647
      raise Invalid, "Enter a nonnegative whole number within the stock limit."
    end

    text.to_i
  end

  def post!(level, target, **attributes)
    owner = account_id
    if [level.account_id, level.location.account_id, product.supplier&.merchant_account&.id].compact.any? { |id| id != owner }
      raise Invalid, "Stock ownership needs review."
    end
    if level.current_quantity.nil? || level.reserved_quantity.nil? || level.reserved_quantity.negative? || target < level.reserved_quantity
      raise Invalid, "Check the count and reserved units."
    end

    before = level.current_quantity
    delta = target - before
    return if delta.zero?

    level.update!(current_quantity: target, account_id: owner)
    StockMovement.create!(
      **attributes, product: product, account_id: owner, user: actor, movement_date: Time.current,
      balance_before: before, balance_after: target, quantity: delta.abs,
      source_location: (level.location if delta.negative?),
      destination_location: (level.location if delta.positive?)
    )
  end
end
