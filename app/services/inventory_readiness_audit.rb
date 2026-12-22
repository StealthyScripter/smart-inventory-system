# Read-only snapshot for an isolated migration rehearsal. IDs only, no customer data.
class InventoryReadinessAudit
  def self.call
    ActiveRecord::Base.while_preventing_writes do
      new.report
    end
  end

  def report
    {
      counts: counts,
      issues: product_issues.merge(stock_issues),
      balance_columns: %w[account_id product_id location_id current_quantity reserved_quantity],
      balances: StockLevel.order(:product_id, :location_id).pluck(
        :account_id, :product_id, :location_id, :current_quantity, :reserved_quantity
      )
    }
  end

  private

  def counts
    {
      products: Product.count,
      stock_levels: StockLevel.count,
      movements: StockMovement.count,
      active_carts: Cart.where(status: "active").count,
      open_orders: Order.where.not(status: %w[delivered cancelled returned]).count,
      pending_payments: Payment.where(status: "pending").count
    }
  end

  def product_issues
    products = Product.left_joins(supplier: :merchant_profile).order(:id)
    implicit = products.where(products: { account_id: nil })

    {
      unowned_products: implicit.where(merchant_profiles: { account_id: nil }).ids,
      supplier_only_products: implicit.where.not(merchant_profiles: { account_id: nil }).ids,
      conflicting_products: products.where("products.account_id <> merchant_profiles.account_id").ids,
      non_merchant_products: products.joins(:account).where.not(accounts: { account_type: %w[individual_merchant enterprise_merchant] }).ids
    }
  end

  def stock_issues
    levels = StockLevel.order(:id)
    joined = levels.joins(:location, :product).left_joins(product: { supplier: :merchant_profile })
    mismatch = <<~SQL
      stock_levels.account_id <> COALESCE(products.account_id, merchant_profiles.account_id)
      OR locations.account_id <> COALESCE(products.account_id, merchant_profiles.account_id)
      OR stock_levels.account_id <> locations.account_id
    SQL

    {
      unassigned_stock_levels: levels.where(account_id: nil).ids,
      unassigned_locations: Location.where(account_id: nil).order(:id).ids,
      conflicting_stock_levels: joined.where(mismatch).ids,
      invalid_quantities: levels.where(<<~SQL).ids
        current_quantity IS NULL OR reserved_quantity IS NULL
        OR current_quantity < 0 OR reserved_quantity < 0 OR reserved_quantity > current_quantity
      SQL
    }
  end
end
