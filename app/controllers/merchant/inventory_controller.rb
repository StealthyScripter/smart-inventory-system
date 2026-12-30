module Merchant
  class InventoryController < BaseController
    before_action -> { require_merchant_permission(:view_inventory) }, only: [:index, :movements]
    before_action -> { require_merchant_permission(:adjust_stock) }, only: [:update, :transfer, :entry]
    before_action :require_visibility_permission, only: [:update_marketplace]

    def index
      @transfer_sites = transfer_sites.order(:name, :id).to_a if can_manage_merchant?(:adjust_stock)
      @packs = UnitConversion.where(product: merchant_products).includes(:product).current if @transfer_sites.present?
      products = merchant_products
      published_ids = Product.publicly_listed.select(:id)
      products = products.where(id: published_ids) if params[:visibility] == "published"
      products = products.where.not(id: published_ids) if params[:visibility] == "local"
      products = products.search(params[:q]) if params[:q].present?
      levels = StockLevel.arel_table
      locations = Location.arel_table
      product_table = Product.arel_table
      quantities = StockLevel.joins(:location).where(levels[:product_id].eq(product_table[:id]))
      if current_merchant_account
        owner = current_merchant_account.id
        owned = locations[:account_id].eq(owner)
        legacy = locations[:account_id].eq(nil).and(product_table[:account_id].eq(nil))
        quantities = quantities.where(levels[:account_id].eq(owner).or(levels[:account_id].eq(nil))).where(owned.or(legacy))
      end
      total = Arel::Nodes::NamedFunction.new("COALESCE", [(levels[:current_quantity] - levels[:reserved_quantity]).sum, Arel::Nodes.build_quoted(0)])
      available = Arel::Nodes::Grouping.new(quantities.select(total).arel.ast)
      products = products.where(available.lt(product_table[:reorder_point])) if params[:stock_status] == "low"
      ordering = params[:sort] == "available" ? available.asc : { name: params[:sort] == "name_desc" ? :desc : :asc }
      @inventory_products = products.includes(:marketplace_listing, stock_levels: :location).order(ordering).order(:id)
      @display_products = @inventory_products.offset(([params[:page].to_i, 1].max - 1) * 25).limit(25)
      @stock_levels = merchant_stock_levels.where(product: @display_products).preload(:active_reservations)
    end

    def movements
      @level = merchant_stock_levels.find(params[:id])
      owner = current_merchant_account&.id
      raise ActiveRecord::RecordNotFound unless @level.product.merchant_account&.id == owner &&
        @level.location.account_id == owner && [nil, owner].include?(@level.account_id)

      rows = @level.product.stock_movements.where(account_id: owner)
      rows = rows.where(source_location_id: @level.location_id).or(rows.where(destination_location_id: @level.location_id))
      @page = params[:page].to_s.to_i.clamp(1, 2_147_483_647)
      @movements = rows.includes(:user, :unit_conversion).order(movement_date: :desc, id: :desc).offset((@page - 1) * 25).limit(26).to_a
      if owner && can_manage_merchant?(:adjust_stock)
        @released_holds = @level.stock_reservations.where(account_id: owner).where.not(released_at: nil)
                                .includes(:released_by).order(released_at: :desc, id: :desc)
      end
    end

    def entry
      product = merchant_products.find(params[:product_id])
      location = transfer_sites.find(params[:location_id])
      result = StockPosting.new(product: product, actor: current_user).entry!(
        location: location, kind: params[:kind], quantity: params[:quantity], token: params[:token],
        reason: params[:reason], units_per_pack: params.fetch(:units_per_pack, 1), conversion_id: params[:conversion_id]
      )
      notice = result == :duplicate ? "Entry already recorded." : "Stock entry recorded at #{location.name}."
      redirect_to merchant_inventory_path, notice: notice, status: :see_other
    rescue StockPosting::Invalid => error
      redirect_to merchant_inventory_path, alert: error.message, status: :see_other
    rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique
      redirect_to merchant_inventory_path, alert: "Entry failed. Check the balance before retrying.", status: :see_other
    end

    def update
      stock_level = merchant_stock_levels.find(params[:id])
      StockPosting.new(product: stock_level.product, actor: current_user).adjust!(
        location: stock_level.location, quantity: inventory_params[:current_quantity],
        token: inventory_params[:token], expected: inventory_params[:expected_quantity], reason: inventory_params[:reason]
      )

      redirect_to merchant_inventory_path, notice: "Inventory was updated."
    rescue StockPosting::Invalid => error
      redirect_to merchant_inventory_path, alert: error.message
    rescue ActiveRecord::RecordInvalid
      redirect_to merchant_inventory_path, alert: "Inventory could not be updated."
    end

    def transfer
      level = merchant_stock_levels.where(location_id: transfer_sites.select(:id)).find(params[:id])
      destination = transfer_sites.find(params[:destination_id])
      return head :forbidden unless level.product.merchant_account == current_merchant_account

      result = StockPosting.new(product: level.product, actor: current_user).transfer!(
        from: level.location, to: destination, quantity: params[:quantity],
        token: params[:token], reason: params[:reason]
      )
      notice = result == :duplicate ? "Transfer already recorded." : "Stock transferred to #{destination.name}."
      redirect_to merchant_inventory_path, notice: notice, status: :see_other
    rescue StockPosting::Invalid => error
      redirect_to merchant_inventory_path, alert: error.message, status: :see_other
    rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique
      redirect_to merchant_inventory_path, alert: "Transfer failed. Check both balances before retrying.", status: :see_other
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

    def transfer_sites
      current_merchant_account ? Location.where(account: current_merchant_account) : Location.none
    end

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
      params.require(:stock_level).permit(:current_quantity, :expected_quantity, :reason, :token)
    end
  end
end
