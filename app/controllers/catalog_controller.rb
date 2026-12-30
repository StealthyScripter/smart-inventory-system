class CatalogController < ApplicationController
  layout "inventory_marketplace"
  skip_before_action :require_login

  def index
    @categories = Category.joins(products: :marketplace_listing).merge(Product.publicly_listed).distinct.order(:name)
    @suppliers = Supplier.joins(products: :marketplace_listing).merge(Product.publicly_listed).distinct.order(:name)
    @product_listings = ::SearchService.new(params.permit(:q, :category_id, :supplier_id, :sort, :page, :min_price, :max_price, :availability)).product_listings(limit: 25)
  end

  def categories
    @categories = Category.joins(:products).merge(Product.publicly_listed).distinct.order(:name).offset(([params[:page].to_i, 1].max - 1) * 25).limit(25)
  end

  def stores
    @stores = SearchService.new(params.permit(:q, :page)).merchants(limit: 25)
  end

  def about
  end

  def for_business
  end

  def show
    @product = Product.publicly_listed.includes(:category, :supplier, :marketplace_listing).find(params[:id])
    @listing = @product.marketplace_listing
    @recommended_products = RecommendationService.new.product_recommendations(@product)
  end
end
