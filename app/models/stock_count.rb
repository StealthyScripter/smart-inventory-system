class StockCount < ApplicationRecord
  belongs_to :account
  belongs_to :location
  belongs_to :user
  belongs_to :posted_by, class_name: "User", optional: true
  has_many :lines, class_name: "StockCountLine", dependent: :restrict_with_error

  RECOUNT = "Stock changed. Cancel this count and recount the location.".freeze

  def self.start!(location:, account:, actor:)
    transaction do
      raise ActiveRecord::RecordNotFound unless location.lock!.account_id == account.id

      count = create!(account: account, location: location, user: actor)
      levels = count.site_levels.order(:id).lock.to_a
      raise StockPosting::Invalid, "No assigned stock at this location." if levels.empty?

      levels.each do |level|
        count.lines.create!(stock_level: level, expected: level.current_quantity, level_updated_at: level.updated_at)
      end
      count
    end
  end

  def site_levels
    StockLevel.where(account_id: account_id, location_id: location_id, product: Product.where(account_id: account_id))
  end

  def post!(actor:, observed:, reason:)
    with_lock do
      next unless status == "open"
      raise StockPosting::Invalid, "Enter a reason for this count." if reason.blank?

      snapshot = lines.order(:stock_level_id).to_a
      products = Product.where(id: site_levels.select(:product_id)).order(:id).lock.index_by(&:id)
      site = Location.where(account_id: account_id).lock.find(location_id)
      levels = site_levels.order(:id).lock.to_a
      unless levels.map(&:id) == snapshot.map(&:stock_level_id)
        raise StockPosting::Invalid, RECOUNT
      end

      snapshot.zip(levels).each do |line, level|
        product = products[level.product_id]
        raise StockPosting::Invalid, RECOUNT unless product && level.updated_at == line.level_updated_at

        value = observed[line.id.to_s]
        movement = StockPosting.new(product: product, actor: actor).adjust!(
          location: site, expected: line.expected, quantity: value, reason: "Count ##{id} – #{reason}"
        )
        line.update!(observed: value.to_s.strip.to_i, stock_movement: movement)
      end
      update!(status: "posted", reason: reason, posted_at: Time.current, posted_by: actor)
    end
  end
end
