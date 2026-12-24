class ProductsController < ApplicationController
  before_action :require_product_catalog_access
  before_action :set_product, only: [:show, :edit, :update, :destroy, :barcode, :qr_code]
  before_action :require_product_read_permission, only: [:show, :barcode, :qr_code]
  before_action :require_product_management_permission, only: [:new, :create, :edit, :update]
  before_action :require_product_ownership_permission, only: [:edit, :update]
  before_action :require_delete_permission, only: [:destroy]

  def index
    @products = product_scope.includes(:category, :supplier, :stock_levels).order(:name)
  end

  def show
    respond_to do |format|
      format.html
      format.json { render json: @product.as_json(only: [:id, :name, :sku, :unit_cost, :selling_price]) }
    end
  end

  def new
    @product = Product.new
    load_form_data
  end

  def create
    @product = Product.new(product_params)
    return unless supplier_assignment_allowed?(@product, :new)
    @product.account = @product.supplier&.merchant_account

    Product.transaction do
      @product.save!
      Location.where(account: @product.account).find_each do |location|
        @product.stock_levels.find_or_create_by!(location: location) do |stock_level|
          stock_level.account = @product.account
          stock_level.current_quantity = 0
          stock_level.reserved_quantity = 0
        end
      end
    end

    redirect_to @product, notice: "Product was successfully created."
  rescue ActiveRecord::RecordInvalid
    load_form_data
    render :new, status: :unprocessable_content
  end

  def edit
    load_form_data
  end

  def update
    @product.assign_attributes(product_params)
    return unless supplier_assignment_allowed?(@product, :edit)

    if @product.save
      redirect_to @product, notice: "Product was successfully updated."
    else
      load_form_data
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    if @product.destroy
      redirect_to products_url, notice: "Product was successfully deleted."
    else
      redirect_to products_url, alert: @product.errors.full_messages.to_sentence
    end
  end

  def barcode
    send_data CodeImageService.barcode_svg(@product.barcode_value || @product.sku),
              filename: "#{@product.sku}-barcode.svg",
              type: "image/svg+xml",
              disposition: "inline"
  end

  def qr_code
    send_data CodeImageService.qr_svg(product_url(@product)),
              filename: "#{@product.sku}-qr.svg",
              type: "image/svg+xml",
              disposition: "inline"
  end

  private

  def set_product
    @product = Product.find(params[:id])
  end

  def load_form_data
    @categories = Category.order(:name)
    @suppliers = manageable_suppliers
  end

  def product_scope
    return Product.all if admin? || regional_manager? || location_manager? || department_manager? || employee? || client?
    Product.owned_by_suppliers(manageable_suppliers.select(:id))
  end

  def require_product_read_permission
    return if product_scope.exists?(id: @product.id)

    render plain: "You don't have permission to access this product.", status: :forbidden
  end

  def supplier_assignment_allowed?(product, template)
    return true if admin? || regional_manager?

    if product.supplier_id.present? && manageable_suppliers.exists?(id: product.supplier_id)
      return true
    end

    load_form_data
    product.errors.add(:supplier, "must belong to your supplier account")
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
      :barcode_value
    )
  end
end
