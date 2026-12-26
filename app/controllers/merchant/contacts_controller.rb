module Merchant
  class ContactsController < BaseController
    before_action -> { require_merchant_permission(:manage_orders) }
    def index
      @kind = params[:kind] == "customers" ? "customers" : "suppliers"
      scope = if @kind == "customers"
        User.where(id: Order.where(id: OrderItem.where(supplier: merchant_suppliers).select(:order_id)).select(:user_id))
      else
        merchant_suppliers
      end
      if params[:q].present?
        term = "%#{scope.klass.sanitize_sql_like(params[:q].strip.downcase)}%"
        columns = @kind == "customers" ? %w[first_name last_name email] : %w[name contact_email]
        scope = scope.where(columns.map { |column| "LOWER(#{column}) LIKE :term" }.join(" OR "), term: term)
      end
      column = @kind == "customers" ? :first_name : :name
      @contacts = scope.order(column => (params[:sort] == "desc" ? :desc : :asc)).order(:id).offset(([params[:page].to_i, 1].max - 1) * 25).limit(25)
    end
  end
end
