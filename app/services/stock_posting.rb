class StockPosting
  class Invalid < StandardError; end

  def initialize(product:, actor:)
    @product = product
    @actor = actor
  end

  def adjust!(location:, quantity:, expected: nil, reason: nil, token: nil)
    target = count(quantity)
    product.with_lock do
      level = product.stock_levels.lock.find_or_initialize_by(location: location)
      if token
        validate_token!(token)
        key = "adjust:#{product.id}:#{actor.id}:#{token}"
        if StockMovement.exists?(operation_key: key)
          raise Invalid, "Adjustment already submitted. Please refresh."
        end
      end
      current = level.current_quantity
      if !expected.nil? && count(expected) != current
        raise Invalid, "The count has changed. Please refresh and check the stock again."
      end

      note = reason.to_s.strip
      raise Invalid, "Enter a reason for the adjustment." if target != current && note.empty?
      post!(level, target, movement_type: "adjustment", operation_key: key, notes: "#{note}: #{current} to #{target}")
    end
  end

  def purchase_receipt!(location:, quantity:, order:, token:, unit_cost: nil)
    units = count(quantity)
    raise Invalid, "Enter a positive receipt quantity." unless units.positive?
    validate_token!(token)
    product.with_lock do
      location.lock!
      unless order.purchase_order_items.exists?(product: product) && order.account_id == account_id
        raise Invalid, "Purchase ownership needs review."
      end
      key = "purchase:#{order.id}:#{product.id}:#{token}"
      previous = StockMovement.find_by(operation_key: key)
      if previous
        unless previous.quantity == units && previous.destination_location_id == location.id && previous.reference == order
          raise Invalid, "This purchase receipt was already used with different details."
        end
        next :duplicate
      end
      level = product.stock_levels.lock.find_or_initialize_by(location: location)
      target = level.current_quantity + units
      raise Invalid, "Receipt exceeds stock limit." if target > 2_147_483_647
      post!(level, target, movement_type: "purchase", reference: order, operation_key: key, notes: "Received #{order.order_number}", unit_cost: unit_cost || product.unit_cost)
      :posted
    end
  end

  def entry!(location:, kind:, quantity:, token:, reason:, units_per_pack: 1, conversion_id: nil)
    raise Invalid, "Choose receive or issue." unless %w[receipt issue].include?(kind)
    raise Invalid, "Enter a reason for issuing stock." if kind == "issue" && reason.blank?

    validate_token!(token)
    product.with_lock do
      raise Invalid, "Check the stock location." unless account_id && location.lock!.account_id == account_id

      pack = product.unit_conversions.find(conversion_id) if conversion_id.present?
      size = pack ? pack.multiplier : count(units_per_pack)
      units = count(quantity) * size
      raise Invalid, "Quantity and pack size must both be positive." if units.zero?
      raise Invalid, "Combined quantity exceeds the stock limit." if units > 2_147_483_647

      key = "entry:#{product.id}:#{actor.id}:#{token}"
      notes = reason.to_s.strip
      previous = StockMovement.find_by(operation_key: key)
      if previous
        unless previous.movement_type == kind && previous.quantity == units && previous.notes == notes &&
            (previous.units_per_pack || 1) == size && previous.unit_conversion_id == pack&.id &&
            (previous.source_location_id || previous.destination_location_id) == location.id
          raise Invalid, "This reference was already used. Refresh to start a new entry."
        end
        next :duplicate
      end

      if pack && !product.unit_conversions.current.include?(pack)
        raise Invalid, "This pack is no longer current. Refresh and choose a current pack."
      end
      level = product.stock_levels.lock.find_or_initialize_by(location: location)
      target = level.current_quantity + (kind == "receipt" ? units : -units)
      raise Invalid, "Insufficient available units." if target < level.reserved_quantity
      raise Invalid, "Receipt exceeds stock limit." if target > 2_147_483_647

      post!(level, target, movement_type: kind, operation_key: key, notes: notes, units_per_pack: size, unit_conversion: pack)
      :posted
    end
  end

  def sell!(location:, quantity:, token:, customer:, sale: nil)
    validate_token!(token)
    units = count(quantity)
    raise Invalid, "Enter at least one unit." if units.zero?

    product.with_lock do
      raise Invalid, "Check the stock location." unless account_id && location.lock!.account_id == account_id

      key = "sale:#{product.id}:#{actor.id}:#{token}"
      raise Invalid, "Sale already recorded. Check sales history." if StockMovement.exists?(operation_key: key)

      level = product.stock_levels.lock.find_by(location: location, account_id: account_id)
      raise Invalid, "Insufficient available units." unless level && level.available_quantity >= units
      price = product.selling_price
      raise Invalid, "Set a selling price on the product." unless price
      raise Invalid, "Sale exceeds the amount limit." if price * units >= 100_000_000

      product.sales_transactions.create!(location: location, user: actor, quantity: units, unit_price: price, store_sale: sale, product_name: product.name, product_sku: product.sku,
        total_amount: price * units, transaction_date: Time.current, customer_name: customer.to_s.strip.presence)
      post!(level, level.current_quantity - units, movement_type: "sale", operation_key: key, notes: "Counter sale")
    end
  end

  def reserve!(level:, quantity:, token:, reason:, expires_at: nil)
    units = count(quantity)
    raise Invalid, "Reserve at least one unit." if units.zero?

    validate_token!(token)
    with_reservation_level(level) do |stock|
      previous = stock.stock_reservations.find_by(user: actor, token: token)
      if previous
        unless previous.quantity == units && previous.reason == reason.to_s.strip && previous.account_id == account_id &&
            previous.expires_at == expires_at
          raise Invalid, "This reference was already used."
        end
        next :duplicate
      end
      raise Invalid, "Choose a future expiry time in UTC." if expires_at && expires_at <= Time.current
      raise Invalid, "Insufficient available units." if units > stock.available_quantity

      stock.update!(reserved_quantity: stock.reserved_quantity + units)
      stock.stock_reservations.create!(user: actor, account_id: account_id, quantity: units,
        token: token, reason: reason.to_s.strip, expires_at: expires_at)
    end
  end

  def release!(level:, reservation_id:, reason: nil)
    with_reservation_level(level) do |stock|
      hold = stock.stock_reservations.where(account_id: account_id).lock.find(reservation_id)
      next :duplicate if hold.released_at
      next :early if actor.nil? && (!hold.expires_at || hold.expires_at > Time.current)
      raise Invalid, "Check reserved stock before releasing." if stock.reserved_quantity < hold.quantity

      stock.update!(reserved_quantity: stock.reserved_quantity - hold.quantity)
      release_reason = actor ? (reason.to_s.strip.presence || "Manual release") : "Expired"
      hold.update!(released_by: actor, released_at: Time.current, release_reason: release_reason)
    end
  end

  def transfer!(from:, to:, quantity:, token:, reason:)
    units = count(quantity)
    raise Invalid, "Choose two different locations." if from.id == to.id
    raise Invalid, "Transfer at least one unit." if units.zero?
    validate_token!(token)

    product.with_lock do
      sites = Location.where(id: [from.id, to.id], account_id: account_id).order(:id).lock.to_a
      raise Invalid, "Both sites must belong to this shop." unless account_id && sites.size == 2

      key = "transfer:#{product.id}:#{actor.id}:#{token}"
      notes = reason.to_s.strip.presence || "Site transfer"
      previous = StockMovement.find_by(operation_key: "#{key}:out")
      if previous
        credit = StockMovement.find_by(operation_key: "#{key}:in")
        unless previous.source_location_id == from.id && previous.quantity == units &&
            previous.notes == notes && credit&.destination_location_id == to.id
          raise Invalid, "This transfer reference has already been used. Refresh before starting a new transfer."
        end
        next :duplicate
      end

      levels = product.stock_levels.where(location_id: sites.map(&:id)).order(:location_id).lock.index_by(&:location_id)
      source = levels.fetch(from.id)
      target = levels[to.id] || product.stock_levels.build(location: to, account_id: account_id)
      raise Invalid, "Insufficient available units." if source.available_quantity < units
      raise Invalid, "Destination exceeds stock limit." if target.current_quantity + units > 2_147_483_647

      post!(source, source.current_quantity - units, movement_type: "transfer", operation_key: "#{key}:out", notes: notes)
      post!(target, target.current_quantity + units, movement_type: "transfer", operation_key: "#{key}:in", notes: notes)
      :posted
    end
  end

  def confirm!(item)
    product.with_lock do
      validate_item!(item)
      remaining = item.quantity
      levels = product.stock_levels.joins(:location)
        .where(account_id: account_id, locations: { account_id: account_id })
        .where("current_quantity > reserved_quantity")
        .order(Arel.sql("current_quantity - reserved_quantity DESC"), :id).lock
      levels.each do |level|
        units = [level.available_quantity, remaining].min
        post!(level, level.current_quantity - units, movement_type: "sale", reference: item,
          operation_key: "confirm:#{item.id}:#{level.id}", notes: "Order #{item.order.order_number} confirmed")
        remaining -= units
        break if remaining.zero?
      end
      raise Invalid, "Insufficient available stock to confirm the entire order." unless remaining.zero?
    end
  end

  def reverse_confirmation!(item)
    product.with_lock do
      validate_item!(item)
      allocations = product.stock_movements.where(reference: item, account_id: account_id, movement_type: "sale").order(:id).to_a
      raise Invalid, "Check the order allocations." unless allocations.sum(&:quantity) == item.quantity

      shipped = item.shipped_quantity
      allocations.each do |allocation|
        used = [shipped, allocation.quantity].min
        shipped -= used
        units = allocation.quantity - used
        next if units.zero?

        level = product.stock_levels.where(account_id: account_id).lock.find_by!(location_id: allocation.source_location_id)
        raise Invalid, "Cancellation exceeds stock limit." if level.current_quantity + units > 2_147_483_647

        post!(level, level.current_quantity + units, movement_type: "return", reference: item,
          unit_cost: allocation.unit_cost, cost_currency: allocation.cost_currency,
          operation_key: "cancel:#{allocation.id}", notes: "Order #{item.order.order_number} cancelled")
      end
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

  def validate_item!(item)
    unless item.product_id == product.id && item.supplier_id == product.supplier_id && item.account_id == account_id
      raise Invalid, "Order ownership needs review."
    end
  end

  def with_reservation_level(level)
    product.with_lock do
      site = Location.lock.find(level.location_id)
      stock = product.stock_levels.lock.find_by!(id: level.id, location: site)
      unless account_id && site.account_id == account_id && stock.account_id == account_id &&
          [nil, account_id].include?(product.supplier&.merchant_account&.id)
        raise Invalid, "Stock ownership needs review."
      end

      yield stock
    end
  end

  def validate_token!(token)
    raise Invalid, "Refresh the page and try again." unless token.to_s.match?(/\A[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\z/)
  end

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
      unit_cost: product.unit_cost, cost_currency: (product.currency if product.unit_cost),
      **attributes, product: product, account_id: owner, user: actor, movement_date: Time.current,
      balance_before: before, balance_after: target, quantity: delta.abs,
      source_location: (level.location if delta.negative?),
      destination_location: (level.location if delta.positive?)
    )
  end
end
