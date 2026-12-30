class MerchantsController < ApplicationController
  layout "inventory_marketplace"
  skip_before_action :require_login

  def show
    discoverable = Supplier.open_for_public_sales.where(shop_status: "public").or(Supplier.open_for_public_sales.where(id: Product.publicly_listed.select(:supplier_id)))
      .or(Supplier.open_for_public_sales.where(id: ServiceListing.publicly_listed.select(:supplier_id)))
    @merchant = discoverable.find_by(id: params[:id])
    return head :not_found unless @merchant
    @categories = Category.joins(:products).merge(Product.publicly_listed.where(supplier_id: @merchant.id)).distinct.order(:name)
    @products = ::SearchService.new(params.permit(:q, :sort, :page, :category_id, :min_price, :max_price, :availability).merge(merchant_id: @merchant.id)).products(limit: 25)
    @services = ::SearchService.new(params.permit(:q, :sort).merge(merchant_id: @merchant.id)).services(limit: 100)
  end
end
