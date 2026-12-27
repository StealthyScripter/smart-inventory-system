module PropertyPortal
  class PaymentEventsController < BaseController
    before_action :require_property_manager
    def create
      charge = RentEntry.where(account: property_account).find(params[:rent_entry_id])
      data = params.require(:property_payment_event).permit(:amount, :received_on, :payment_method, :reference, :reason, :submission_token)
      PropertyPayments.receipt!(charge, actor: current_user, attributes: data)
      redirect_to property_rent_entry_path(charge, **manager_record_context_options(charge)), notice: "Manual receipt recorded.", status: :see_other
    rescue PropertyPayments::Invalid, ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique => error
      redirect_to property_rent_entry_path(charge, **manager_record_context_options(charge)), alert: error.message, status: :see_other
    end
  end
end
