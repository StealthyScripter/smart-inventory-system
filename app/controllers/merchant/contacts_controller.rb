module Merchant
  class ContactsController < BaseController
    before_action -> { require_merchant_permission(:manage_orders) }
    before_action do
      head :forbidden unless current_merchant_account
      @kind = params[:kind] == "customers" ? "customers" : "suppliers"
    end
    def index
      scope = records
      term = "%#{scope.klass.sanitize_sql_like(params[:q].to_s.strip.downcase)}%"
      columns = @kind == "customers" ? %w[name email phone] : %w[name contact_person contact_email supplied_categories]
      scope = scope.where(columns.map { |column| "LOWER(#{column}) LIKE :term" }.join(" OR "), term: term) if params[:q].present?
      field = @kind == "customers" ? :archived_at : :contact_archived_at
      if params[:status] == "archived"
        scope = scope.where.not(field => nil)
      elsif params[:status] != "all"
        scope = scope.where(field => nil)
      end
      @contacts = scope.order(name: params[:sort] == "desc" ? :desc : :asc).offset(([params[:page].to_i, 1].max - 1) * 25).limit(25)
    end
    def show
      @contact = records.find(params[:id])
      @orders = if @kind == "customers" && @contact.platform_user_id
        Order.where(user_id: @contact.platform_user_id, id: OrderItem.where(supplier: merchant_suppliers).select(:order_id)).order(id: :desc).limit(25)
      else []
      end
    end
    def new
      @contact = @kind == "customers" ? MerchantCustomer.new : Supplier.new
      load_choices
    end
    def edit
      @contact = records.find(params[:id])
      load_choices
      render :new
    end
    def create
      @contact = @kind == "customers" ? MerchantCustomer.new(account: current_merchant_account) : Supplier.new(owner_account: current_merchant_account)
      persist
    end
    def update
      @contact = records.find(params[:id])
      persist
    end
    def archive
      @contact = records.find(params[:id])
      field = @kind == "customers" ? :archived_at : :contact_archived_at
      @contact.with_lock do
        @contact.update!(field => Time.current)
        AuditLog.record!(actor: current_user, auditable: @contact, action: "merchant_contact_archived")
      end
      redirect_to merchant_contacts_path(kind: @kind), status: :see_other
    end
    private
    def records
      return MerchantCustomer.where(account: current_merchant_account) if @kind == "customers"
      Supplier.where(owner_account: current_merchant_account).or(Supplier.where(id: merchant_suppliers.select(:id)))
    end
    def load_choices
      @products = merchant_products.order(:name)
      @users = User.where(id: Order.where(id: OrderItem.where(supplier: merchant_suppliers).select(:order_id)).select(:user_id)).order(:first_name)
    end
    def persist
      load_choices
      data = params.require(:contact).permit(:name, :phone, :email, :address, :notes, :contact_person, :supplied_categories, :platform_user_id, :lock_version, product_ids: [])
      ids = Array(data.delete(:product_ids)).reject(&:blank?).uniq
      selected = @products.where(id: ids).to_a
      raise ActiveRecord::RecordNotFound unless selected.size == ids.size
      data = data.except(:contact_person, :supplied_categories) if @kind == "customers"
      data = data.except(:platform_user_id) if @kind == "suppliers"
      @users.find(data[:platform_user_id]) if data[:platform_user_id].present?
      @contact.transaction do
        @contact.assign_attributes(data)
        @contact.save!
        @contact.supplied_products = selected if @kind == "suppliers"
        AuditLog.record!(actor: current_user, auditable: @contact, action: "merchant_contact_saved", details: { changes: @contact.previous_changes })
      end
      redirect_to merchant_contact_path(@contact, kind: @kind), status: :see_other
    rescue ActiveRecord::RecordInvalid
      render :new, status: :unprocessable_content
    rescue ActiveRecord::StaleObjectError
      @contact.errors.add(:base, "Record changed; reload before editing")
      render :new, status: :conflict
    end
  end
end
