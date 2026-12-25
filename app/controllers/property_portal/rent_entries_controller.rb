module PropertyPortal
  class RentEntriesController < RecordsController
    def index
      @charges = records.includes(:tenant, :property).order(period: :desc, id: :desc)
      if params[:q].present?
        @charges = @charges.joins(:tenant).where("LOWER(tenants.name) LIKE ?", "%#{Tenant.sanitize_sql_like(params[:q].downcase)}%")
      end
      case params[:status]
      when "paid" then @charges = @charges.where("amount_paid = amount_due")
      when "overdue" then @charges = @charges.where(due_on: ...Date.current).where("amount_paid < amount_due")
      when "partially_paid", "unpaid"
        @charges = @charges.where("due_on IS NULL OR due_on >= ?", Date.current).where("amount_paid < amount_due")
        @charges = params[:status] == "unpaid" ? @charges.where(amount_paid: 0) : @charges.where("amount_paid > 0")
      end
      @charges = @charges.offset(([params[:page].to_i, 1].max - 1) * 25).limit(25)
    end
    def show
      @charge = records.includes(:tenant, :property_payment_events).find(params[:id])
    end
    def create
      @record = RentEntry.new(account: property_account)
      @record.assign_attributes(record_params)
      save_record
    rescue PropertyPayments::Invalid => error
      @record.errors.add(:base, error.message)
      render "property_portal/records/form", status: :unprocessable_content
    end
    private
    def load_definition
      @record_class = RentEntry
      @fields = { tenant_id: Tenant, property_lease_id: :lease, charge_type: :charge_type, period: :date, due_on: :date,
        amount_due: :money, amount_paid: :money, received_on: :date, payment_method: :text, reference: :text, receipt_reason: :textarea, notes: :textarea }
      @collection_path = "/property/rent_entries"
    end
    def record_params
      data = super
      data[:amount_due] = PropertyPayments.money(data[:amount_due]) if data[:amount_due].present?
      data[:amount_paid] = PropertyPayments.money(data[:amount_paid]) if data[:amount_paid].present?
      data[:property_lease_id] = PropertyLease.where(account: property_account).find(data[:property_lease_id]).id if data[:property_lease_id].present?
      data.merge(property_recorder: current_user)
    end
    def update
      @record = records.find(params[:id])
      @record.with_lock do
        data = record_params
        if data[:lock_version].present? && data[:lock_version].to_i != @record.lock_version
          raise ActiveRecord::StaleObjectError.new(@record, "update")
        end
        @record.assign_attributes(data)
        save_record
      end
    rescue ActiveRecord::StaleObjectError
      @record.errors.add(:base, "Payment record changed; reload before editing.")
      render "property_portal/records/form", status: :conflict
    rescue PropertyPayments::Invalid => error
      @record.errors.add(:base, error.message)
      render "property_portal/records/form", status: :unprocessable_content
    end
    public :update
  end
end
