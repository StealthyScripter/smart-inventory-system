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

  def entry!(location:, kind:, quantity:, token:, reason:, units_per_pack: 1)
    size = count(units_per_pack)
    units = count(quantity) * size
    raise Invalid, "Quantity and pack size must both be positive." if units.zero?
    raise Invalid, "Combined quantity exceeds the stock limit." if units > 2_147_483_647
    raise Invalid, "Choose receive or issue." unless %w[receipt issue].include?(kind)

    validate_token!(token)
    product.with_lock do
      raise Invalid, "Check the stock location." unless account_id && location.lock!.account_id == account_id

      key = "entry:#{product.id}:#{actor.id}:#{token}"
      notes = reason.to_s.strip
      previous = StockMovement.find_by(operation_key: key)
      if previous
        unless previous.movement_type == kind && previous.quantity == units && previous.notes == notes &&
            (previous.units_per_pack || 1) == size &&
            (previous.source_location_id || previous.destination_location_id) == location.id
          raise Invalid, "This reference was already used. Refresh to start a new entry."
        end
        next :duplicate
      end

      level = product.stock_levels.lock.find_or_initialize_by(location: location)
      target = level.current_quantity + (kind == "receipt" ? units : -units)
      raise Invalid, "Insufficient available units." if target < level.reserved_quantity
      raise Invalid, "Receipt exceeds stock limit." if target > 2_147_483_647

      post!(level, target, movement_type: kind, operation_key: key, notes: notes, units_per_pack: size)
      :posted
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
      **attributes, product: product, account_id: owner, user: actor, movement_date: Time.current,
      balance_before: before, balance_after: target, quantity: delta.abs,
      source_location: (level.location if delta.negative?),
      destination_location: (level.location if delta.positive?)
    )
  end
end
