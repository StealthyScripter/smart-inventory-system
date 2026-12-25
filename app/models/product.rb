class Product < ApplicationRecord
  include SoftDeletable
  include ImageAttachmentValidatable
  include MarketplaceTaggable

  MARKETPLACE_STATUSES = %w[draft public private archived].freeze
  LISTING_SCOPES = %w[local marketplace both].freeze

  belongs_to :category
  belongs_to :supplier, optional: true
  belongs_to :account, optional: true
  has_many :stock_movements, dependent: :restrict_with_error
  has_many :stock_levels, dependent: :destroy
  has_many :unit_conversions, dependent: :restrict_with_error
  has_many :purchase_order_items, dependent: :restrict_with_error
  has_many :sales_transactions, dependent: :restrict_with_error
  has_many :demand_forecasts, dependent: :destroy
  has_many :cart_items, dependent: :destroy
  has_many :order_items, dependent: :restrict_with_error
  has_many :reviews, dependent: :destroy
  has_many :reports, as: :reportable, dependent: :destroy
  has_many :moderation_actions, as: :moderatable, dependent: :destroy
  has_one :marketplace_listing, dependent: :destroy
  has_one_attached :featured_image
  has_many_attached :images

  validates :name, :sku, presence: true
  validates :sku, uniqueness: true
  validates :unit_cost, :selling_price, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :reorder_point, :lead_time_days, numericality: { greater_than: 0 }
  validates :marketplace_status, inclusion: { in: MARKETPLACE_STATUSES }
  validates :listing_scope, inclusion: { in: LISTING_SCOPES }
  validates :barcode_value, uniqueness: true, allow_blank: true
  validates_image_attachments :featured_image, :images

  before_validation :assign_generated_sku, on: :create
  before_validation :assign_barcode_value
  after_save :ensure_marketplace_listing

  scope :marketplace_available, -> { where(listing_scope: ["marketplace", "both"]) }
  scope :local_only, -> { where(listing_scope: "local") }
  scope :marketplace_supplier_available, -> { where(supplier_id: nil).or(where(supplier_id: Supplier.open_for_public_sales.select(:id))) }
  scope :publicly_listed, -> { active_records.marketplace_supplier_available.where(marketplace_status: "public").joins(:marketplace_listing).merge(MarketplaceListing.visible.products).marketplace_available }
  scope :active_marketplace, -> { where.not(marketplace_status: "archived") }
  scope :owned_by_suppliers, ->(supplier_ids) { where(supplier_id: supplier_ids) }
  scope :owned_by_account, ->(account) { where(account: account) }
  scope :search, lambda { |query|
    return all if query.blank?

    left_joins(:category, :supplier)
      .where(text_match(query, :name, :sku, :description, :search_tags, Category.arel_table[:name], Supplier.arel_table[:name]))
  }
  scope :for_category, ->(category_id) { category_id.present? ? where(category_id: category_id) : all }
  scope :for_supplier, ->(supplier_id) { supplier_id.present? ? where(supplier_id: supplier_id) : all }

  def self.catalog_sorted(sort)
    case sort
    when "price_asc"
      order(Arel.sql("COALESCE(products.selling_price, 0) ASC"), :name)
    when "price_desc"
      order(Arel.sql("COALESCE(products.selling_price, 0) DESC"), :name)
    when "newest"
      order(created_at: :desc)
    when "rating"
      left_joins(:reviews)
        .group("products.id")
        .order(Arel.sql("AVG(reviews.rating) DESC"), :name)
    else
      order(:name)
    end
  end

  def total_stock
    return stock_levels.sum(&:current_quantity) if stock_levels.loaded?

    stock_levels.sum(:current_quantity)
  end

  def available_stock
    return stock_levels.sum { |stock_level| stock_level.current_quantity - stock_level.reserved_quantity } if stock_levels.loaded?

    stock_levels.sum("current_quantity - reserved_quantity")
  end

  def allocatable_stock_levels
    owner = merchant_account
    supplier_owner = supplier&.merchant_account
    return stock_levels.none unless owner&.active? && (supplier_owner.nil? || supplier_owner.id == owner.id)

    stock_levels.joins(:location)
      .where(account_id: owner.id, locations: { account_id: owner.id })
      .where("stock_levels.current_quantity > stock_levels.reserved_quantity")
  end

  def allocatable_stock
    allocatable_stock_levels.sum("stock_levels.current_quantity - stock_levels.reserved_quantity")
  end

  def publicly_listed?
    marketplace_listing&.visible? && marketplace_listing.listing_type == "product" &&
      marketplace_status == "public" && listing_scope.in?(%w[marketplace both]) && discarded_at.nil? &&
      (supplier_id.nil? || Supplier.open_for_public_sales.exists?(id: supplier_id))
  end

  def customer_availability
    return "Unavailable" if marketplace_listing&.availability.in?(%w[unavailable out_of_stock])
    return "Preorder" if marketplace_listing&.availability == "preorder"
    return "Availability to be confirmed" unless stock_levels.exists?

    allocatable_stock.positive? ? "In stock" : "Out of stock"
  end

  def orderable_quantity?(quantity)
    return false if marketplace_listing&.availability.in?(%w[unavailable out_of_stock])
    return true if marketplace_listing&.availability == "preorder" || !stock_levels.exists?

    quantity <= allocatable_stock
  end

  def average_rating
    reviews.published.average(:rating).to_f
  end

  def merchant_account
    account || supplier&.merchant_account
  end

  def currency
    merchant_account&.currency || "USD"
  end

  def soft_delete!
    update!(discarded_at: Time.current, marketplace_status: "archived")
  end

  def restore!
    update!(discarded_at: nil, marketplace_status: "public")
  end

  private

  def ensure_marketplace_listing
    return unless marketplace_status == "public" && %w[marketplace both].include?(listing_scope)
    return if marketplace_listing.present?

    create_marketplace_listing!(
      account: merchant_account,
      title: name,
      public_description: description,
      public_price: selling_price,
      status: "active",
      visibility: "public",
      listing_type: "product",
      search_tags: search_tags
    )
  end

  def assign_generated_sku
    self.sku = SkuGenerator.call(self) if sku.blank?
  end

  def assign_barcode_value
    self.barcode_value = sku if barcode_value.blank? && sku.present?
  end
end
