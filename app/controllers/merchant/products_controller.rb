module Merchant
  class ProductsController < BaseController
    before_action -> { require_merchant_permission(:manage_catalog) }
    before_action :set_product, only: [:show, :edit, :update, :add_conversion]

    def show
    end

    def index
      scope = merchant_products.includes(:category, :supplier, :stock_levels, :marketplace_listing)
      scope = scope.where.not(marketplace_status: "archived") unless params[:status] == "archived"
      scope = scope.search(params[:q]) if params[:q].present?
      scope = scope.where(category_id: params[:category_id]) if params[:category_id].present?
      scope = scope.where(marketplace_status: params[:status]) if Product::MARKETPLACE_STATUSES.include?(params[:status])
      sort = { "name_desc" => { name: :desc }, "price_asc" => { selling_price: :asc }, "price_desc" => { selling_price: :desc } }.fetch(params[:sort], { name: :asc })
      @categories = Category.where(id: merchant_products.select(:category_id)).order(:name)
      @products = scope.order(sort).order(:id).offset(([params[:page].to_i, 1].max - 1) * 25).limit(25)
    end

    def new
      @product = Product.new(supplier: default_supplier)
      load_form_data
    end

    def create
      @product = Product.new(product_params)
      @product.account ||= current_merchant_account
      return unless supplier_assignment_allowed?(:new)

      Product.transaction do
        @product.save!
        sync_marketplace_listing!
        Location.where(account: current_merchant_account).find_each do |location|
          @product.stock_levels.find_or_create_by!(location: location) do |stock_level|
            stock_level.account = current_merchant_account
            stock_level.current_quantity = 0
            stock_level.reserved_quantity = 0
          end
        end
      end

      redirect_to merchant_products_path, notice: "Product was successfully created."
    rescue ActiveRecord::RecordInvalid
      load_form_data
      render :new, status: :unprocessable_content
    end

    def edit
      load_form_data
    end

    def add_conversion
      values = params.require(:unit_conversion).permit(:name, :base_unit, :multiplier, :effective_on)
      @product.with_lock { @product.unit_conversions.create!(values) }
      redirect_to edit_merchant_product_path(@product), notice: "Pack saved.", status: :see_other
    rescue ActiveRecord::RecordInvalid => error
      redirect_to edit_merchant_product_path(@product), alert: error.record.errors.full_messages.to_sentence, status: :see_other
    end

    def update
      @product.assign_attributes(product_params)
      @product.account ||= current_merchant_account
      return unless supplier_assignment_allowed?(:edit)

      if @product.save
        sync_marketplace_listing!
        redirect_to merchant_products_path, notice: "Product was successfully updated."
      else
        load_form_data
        render :edit, status: :unprocessable_content
      end
    end

    private

    def set_product
      @product = merchant_products.find(params[:id])
    end

    def load_form_data
      @categories = Category.order(:name)
      @suppliers = merchant_suppliers
    end

    def default_supplier
      merchant_suppliers.first
    end

    def supplier_assignment_allowed?(template)
      return true if @product.supplier_id.present? && merchant_suppliers.exists?(id: @product.supplier_id)

      load_form_data
      @product.errors.add(:supplier, "must belong to your supplier account")
      render template, status: :unprocessable_content
      false
    end

    def product_params
      params.require(:product).permit(
        :name,
        :sku,
        :description,
        :unit_cost,
        :selling_price,
        :reorder_point,
        :lead_time_days,
        :category_id,
        :supplier_id,
        :marketplace_status,
        :listing_scope,
        :marketplace_tag_list,
        :featured_image,
        images: []
      )
    end

    def marketplace_listing_params
      params.fetch(:marketplace_listing, {}).permit(
        :title,
        :public_description,
        :public_price,
        :sale_price,
        :availability,
        :status,
        :visibility,
        :shipping_eligible,
        :search_tags,
        :featured_media_url
      )
    end

    def sync_marketplace_listing!
      listing_attributes = marketplace_listing_params
      return if listing_attributes.blank?

      listing = @product.marketplace_listing || @product.build_marketplace_listing(
        account: @product.merchant_account,
        listing_type: "product"
      )
      listing.assign_attributes(listing_attributes)
      listing.title = @product.name if listing.title.blank?
      listing.account ||= @product.merchant_account
      listing.listing_type = "product"
      listing.save!
    end
  end
end
