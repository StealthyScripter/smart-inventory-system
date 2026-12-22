module Merchant
  class InventoryController < BaseController
    before_action -> { require_merchant_permission(:view_inventory) }, only: [:index]
    before_action -> { require_merchant_permission(:adjust_stock) }, only: [:update]
    before_action :require_visibility_permission, only: [:update_marketplace]

    def index
      @stock_levels = merchant_stock_levels
      @inventory_products = merchant_products
                            .includes(:marketplace_listing, stock_levels: :location)
                            .order(:name)
    end

    def update
      stock_level = merchant_stock_levels.find(params[:id])
      quantity = inventory_params[:current_quantity].to_i
      previous_quantity = stock_level.current_quantity

      StockLevel.transaction do
        stock_level.update!(current_quantity: quantity)
        StockMovement.create!(
          product: stock_level.product,
          account: current_merchant_account,
          destination_location: stock_level.location,
          movement_type: "adjustment",
          quantity: (quantity - previous_quantity).abs,
          user: current_user,
          movement_date: Time.current,
          notes: "Merchant inventory adjustment"
        ) if quantity != previous_quantity
      end

      redirect_to merchant_inventory_path, notice: "Inventory was updated."
    rescue ActiveRecord::RecordInvalid
      redirect_to merchant_inventory_path, alert: "Inventory could not be updated."
    end

    def update_marketplace
      product = merchant_products.find(params[:product_id])

      notice = product.with_lock do
        if params[:visibility_choice] == "marketplace"
          product.update!(listing_scope: "both", marketplace_status: "public")
          # Product's after_save creates the listing on first publication.
          listing = product.marketplace_listing
          listing.update!(
            account: product.merchant_account,
            title: listing.title.presence || product.name,
            public_description: listing.public_description.presence || product.description,
            public_price: listing.public_price || product.selling_price,
            status: "active", visibility: "public", listing_type: "product"
          )
          "#{product.name} is ready for marketplace listing."
        else
          product.update!(listing_scope: "local", marketplace_status: "private")
          product.marketplace_listing&.update!(status: "hidden", visibility: "private")
          "#{product.name} will stay private/local."
        end
      end
      redirect_to visibility_return_path, notice: notice
    rescue ActiveRecord::RecordInvalid
      redirect_to visibility_return_path, alert: "Marketplace visibility could not be updated."
    end

    private

    def require_visibility_permission
      case params[:visibility_choice]
      when "marketplace" then require_merchant_permission(:publish_listings)
      when "local" then require_merchant_permission(:archive_listings)
      else head :unprocessable_content
      end
    end

    def visibility_return_path
      can_manage_merchant?(:view_inventory) ? merchant_inventory_path : merchant_products_path
    end

    def inventory_params
      params.require(:stock_level).permit(:current_quantity)
    end
  end
end
