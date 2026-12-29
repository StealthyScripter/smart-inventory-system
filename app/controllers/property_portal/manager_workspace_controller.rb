module PropertyPortal
  class ManagerWorkspaceController < BaseController
    before_action :require_property_manager, except: [:profile]
    before_action :load_property, only: [:show, :unit]
    PROPERTY_TABS = %w[profile units maintenance payments].freeze
    UNIT_TABS = %w[tenants condition lease payments maintenance].freeze
    STATUS_GROUPS = { "new" => ["submitted"], "pending" => %w[acknowledged in_progress], "completed" => %w[resolved closed] }.freeze

    def index
      @assigned = Property.where(account: property_account)
      @property_count = @assigned.count
      @occupied_count = @assigned.where(occupancy_status: "occupied").count
      @unit_counts = PropertyUnit.where(account: property_account, property: @assigned).group(:property_id).count
      @occupied_unit_counts = PropertyUnit.where(account: property_account, property: @assigned, occupancy_status: "occupied").group(:property_id).count
      @new_requests = MaintenanceRequest.where(account: property_account, property: @assigned, status: "submitted").group(:property_id).count
      scope = @assigned
      if params[:q].present?
        term = "%#{Property.sanitize_sql_like(params[:q].to_s.downcase)}%"
        scope = scope.where("LOWER(name) LIKE :q OR LOWER(address) LIKE :q OR LOWER(identifier) LIKE :q OR LOWER(unit_number) LIKE :q", q: term)
      end
      @projects = scope.order(:name, :id).offset((helpers.page_number - 1) * 25).limit(25)
    end

    def show
      @workspace_level = "property"
      @section = params[:section].presence || "units"
      return head :not_found unless PROPERTY_TABS.include?(@section)
      prepare
    end

    def unit
      @workspace_unit = params[:unit_id].present? ? @workspace_property.property_units.find(params[:unit_id]) : @workspace_property.default_rental_unit
      return redirect_to property_project_path(@workspace_property, section: "units") if params[:unit_id].blank? && @workspace_property.property_units.count > 1
      @workspace_level = "unit"
      @section = params[:section].presence || "tenants"
      return head :not_found unless UNIT_TABS.include?(@section)
      prepare
      render :show unless performed?
    end

    def profile
    end

    private

    def load_property
      @workspace_property = Property.where(account: property_account).find(params[:property_id])
    end

    def prepare
      @requests = unit_records(MaintenanceRequest)
      @request_counts = STATUS_GROUPS.transform_values { |statuses| @requests.where(status: statuses).count }
      @current_tenants = unit_records(Tenant).where(active: true, status: "active").order(:name)
      case @section
      when "profile"
        prepare_payments
        @submitted_requests = @requests.where(status: "submitted").includes(:tenant).order(reported_on: :desc, id: :desc).limit(10)
      when "units"
        @units = @workspace_property.property_units.order(:name)
        @units = @units.where(occupancy_status: params[:occupancy]) if params[:occupancy].in?(%w[occupied vacant unknown])
        if params[:q].present?
          term = "%#{PropertyUnit.sanitize_sql_like(params[:q].to_s.downcase)}%"
          matches = Tenant.where(account: property_account, property: @workspace_property).where("LOWER(name) LIKE ?", term)
          base = @units
          @units = base.where("LOWER(name) LIKE ?", term).or(base.where(id: matches.select(:property_unit_id)))
          @units = @units.or(base.where(default_unit: true)) if matches.where(property_unit_id: nil).exists?
        end
        @units = @units.offset((helpers.page_number - 1) * 25).limit(25)
      when "tenants"
        @tenants = unit_records(Tenant).includes(:property_leases).order(active: :desc, name: :asc).offset((helpers.page_number - 1) * 25).limit(25)
      when "condition"
        @conditions = unit_records(PropertyCondition).includes(:tenant, :property_documents).order(inspection_date: :desc, id: :desc).offset((helpers.page_number - 1) * 25).limit(25)
      when "lease"
        @leases = unit_records(PropertyLease).includes(:tenants, :property_documents).order(start_date: :desc, id: :desc).offset((helpers.page_number - 1) * 25).limit(25)
      when "maintenance"
        prepare_maintenance
      when "payments"
        prepare_payments
      end
    rescue Date::Error
      render plain: "Choose a valid payment period (YYYY-MM)", status: :bad_request
    end

    def prepare_maintenance
      scope = @requests.includes(:tenant)
      if STATUS_GROUPS.key?(params[:status])
        scope = scope.where(status: STATUS_GROUPS.fetch(params[:status]))
      elsif MaintenanceRequest::STATUSES.include?(params[:status])
        scope = scope.where(status: params[:status])
      end
      if params[:q].present?
        term = "%#{MaintenanceRequest.sanitize_sql_like(params[:q].to_s.downcase)}%"
        units = @workspace_property.property_units.where("LOWER(name) LIKE ?", term)
        scope = scope.where("LOWER(maintenance_requests.title) LIKE :q OR LOWER(maintenance_requests.description) LIKE :q OR maintenance_requests.property_unit_id IN (:units) OR (maintenance_requests.property_unit_id IS NULL AND :legacy)", q: term, units: units.pluck(:id), legacy: units.where(default_unit: true).exists?)
      end
      @maintenance = scope.order(reported_on: :desc, id: :desc).offset((helpers.page_number - 1) * 25).limit(25)
    end

    def unit_records(model)
      @workspace_unit ? @workspace_unit.records(model) : model.where(account: property_account, property: @workspace_property)
    end

    def prepare_payments
      all = unit_records(RentEntry)
      @period = params[:period].presence || "all"
      @period_options = (all.distinct.order(period: :desc).pluck(:period).map { |day| day.strftime("%Y-%m") } + [Date.current.strftime("%Y-%m")]).uniq.sort.reverse
      scope = all
      unless @period == "all"
        raise Date::Error unless @period.is_a?(String) && @period.match?(/\A\d{4}-\d{2}\z/)
        first = Date.strptime(@period, "%Y-%m")
        scope = scope.where(period: first..first.end_of_month)
      end
      rent = scope.where(charge_type: "rent")
      @rent_due = rent.sum(:amount_due)
      @rent_paid = rent.sum(:amount_paid)
      @rent_balance = @rent_due - @rent_paid
      @charges = scope.includes(:tenant).order(period: :desc, id: :desc).offset((helpers.page_number - 1) * 25).limit(25)
    end
  end
end
