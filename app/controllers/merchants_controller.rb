class MerchantsController < ApplicationController
  skip_before_action :require_login

  def show
    discoverable = Supplier.open_for_public_sales.where(shop_status: "public").or(Supplier.open_for_public_sales.where(id: Product.publicly_listed.select(:supplier_id)))
      .or(Supplier.open_for_public_sales.where(id: ServiceListing.publicly_listed.select(:supplier_id)))
    @merchant = discoverable.find_by(id: params[:id])
    return head :not_found unless @merchant
    @products = ::SearchService.new(params.permit(:q, :sort).merge(merchant_id: @merchant.id)).products(limit: 100)
    @services = ::SearchService.new(params.permit(:q, :sort).merge(merchant_id: @merchant.id)).services(limit: 100)
  end
end
