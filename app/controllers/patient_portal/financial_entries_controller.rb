module PatientPortal
  class FinancialEntriesController < BaseController
    before_action -> { require_clinic_permission(:billing) }
    def create
      invoice = PatientInvoice.where(account: clinic_account).find(params[:patient_invoice_id])
      data = params.require(:patient_financial_entry).permit(:entry_type, :amount, :entry_date, :payment_method, :reference, :submission_token, :reason, :internal_notes, :reversal_of_id)
      ClinicBilling.post!(invoice, actor: current_user, attributes: data)
      redirect_to patient_patient_invoice_path(invoice), notice: "Manual transaction recorded.", status: :see_other
    rescue ClinicBilling::Invalid, ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique => error
      redirect_to patient_patient_invoice_path(invoice), alert: error.message, status: :see_other
    end
  end
end
