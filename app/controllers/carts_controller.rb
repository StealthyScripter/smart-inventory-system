class CartsController < ApplicationController
  layout "inventory_marketplace"
  before_action :require_customer_access

  def show
    @cart = current_cart
  end

  def create
    product = Product.publicly_listed.find(params[:product_id])
    edit_cart do
      item = current_cart.cart_items.find_or_initialize_by(product: product)
      item.quantity = item.persisted? ? item.quantity + requested_quantity : requested_quantity
      item.save!
    end

    redirect_to cart_path, notice: "Product was added to your cart."
  rescue ActiveRecord::RecordNotFound
    redirect_to catalog_path, alert: "Product is not available."
  rescue ActiveRecord::RecordInvalid => error
    redirect_to cart_path, alert: error.record.errors.full_messages.to_sentence.presence || "Please refresh your cart."
  end

  def update
    edit_cart { current_cart.cart_items.find(params[:item_id]).update!(quantity: requested_quantity) }

    redirect_to cart_path, notice: "Cart was updated."
  rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotFound
    redirect_to cart_path, alert: "Please refresh your cart and check that the item is available."
  end

  def destroy
    edit_cart { current_cart.cart_items.find(params[:item_id]).destroy! }
    redirect_to cart_path, notice: "Item was removed from your cart."
  rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotFound
    redirect_to cart_path, alert: "Please refresh your cart."
  end

  private

  def edit_cart
    current_cart.with_lock do
      raise ActiveRecord::RecordInvalid, current_cart unless current_cart.status == "active"

      yield
    end
  end

  def require_customer_access
    return if customer?

    redirect_to login_path, alert: "Please log in as a customer to use the cart."
  end

  def current_cart
    @current_cart ||= Cart.find_or_create_by!(user: current_user, status: "active") do |cart|
      cart.customer_account = current_customer_account
    end
  end

  def requested_quantity
    quantity = Integer(params.fetch(:quantity, 1).to_s, 10) rescue nil
    unless quantity && quantity.between?(1, 2_147_483_647)
      current_cart.errors.add(:base, "Enter a positive whole quantity within the stock limit.")
      raise ActiveRecord::RecordInvalid, current_cart
    end
    quantity
  end
end
