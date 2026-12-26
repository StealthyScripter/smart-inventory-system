module Merchant
  class ExpensesController < BaseController
    before_action do
      head :forbidden unless current_merchant_account && can_manage_merchant?(:manage_orders)
    end
    before_action :load_suppliers

    def index
      scope = records
      if params[:q].present?
        term = "%#{BusinessExpense.sanitize_sql_like(params[:q])}%"
        scope = scope.where("description LIKE :q OR reference LIKE :q OR payee LIKE :q", q: term)
      end
      scope = scope.where(category: params[:category]) if params[:category].present?
      scope = scope.where("expense_date >= ?", Date.iso8601(params[:from])) if params[:from].present?
      scope = scope.where("expense_date <= ?", Date.iso8601(params[:to])) if params[:to].present?
      @total = scope.sum(:amount)
      @categories = records.distinct.order(:category).pluck(:category)
      @expenses = scope.order(expense_date: :desc, id: :desc).offset(([params[:page].to_i, 1].max - 1) * 25).limit(25)
    rescue Date::Error
      render plain: "Choose valid reporting dates", status: :bad_request
    end

    def show
      @expense = records.find(params[:id])
    end

    def new
      @expense = BusinessExpense.new(expense_date: Date.current, submission_token: SecureRandom.uuid)
    end

    def create
      data = expense_params.except(:lock_version)
      @expense = records.new(data.merge(user: current_user, reference: "EXP-#{SecureRandom.uuid}", currency: current_merchant_account.currency))
      current_merchant_account.with_lock do
        previous = records.find_by(submission_token: data[:submission_token])
        if previous
          same = data.to_h.all? { |key, value| previous.public_send(key).to_s == @expense.public_send(key).to_s }
          return head :conflict unless same
          return redirect_to merchant_expense_path(previous), status: :see_other
        end
        @expense.save!
      end
      redirect_to merchant_expense_path(@expense), status: :see_other
    rescue ActiveRecord::RecordInvalid
      render :new, status: :unprocessable_content
    end

    def edit
      @expense = records.find(params[:id])
    end

    def update
      @expense = records.find(params[:id])
      @expense.recording_user = current_user
      @expense.update!(expense_params.except(:submission_token))
      redirect_to merchant_expense_path(@expense), status: :see_other
    rescue ActiveRecord::StaleObjectError
      render plain: "This expense changed. Reload before correcting it.", status: :conflict
    rescue ActiveRecord::RecordInvalid
      render :edit, status: :unprocessable_content
    end

    private

    def records
      BusinessExpense.where(account: current_merchant_account)
    end

    def load_suppliers
      @suppliers = Supplier.where(owner_account: current_merchant_account).or(Supplier.where(id: merchant_suppliers.select(:id))).order(:name)
    end

    def expense_params
      data = params.require(:business_expense).permit(:submission_token, :expense_date, :description, :category, :amount, :supplier_id, :payee, :notes, :lock_version, :change_reason)
      @suppliers.find(data[:supplier_id]) if data[:supplier_id].present?
      data
    end
  end
end
