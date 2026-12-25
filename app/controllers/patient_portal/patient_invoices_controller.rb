require "csv"
module PatientPortal
  class PatientInvoicesController < RecordsController
    before_action -> { require_clinic_permission(:billing) }
    def index
      @invoices = records.includes(:patient, :patient_financial_entries).order(invoice_date: :desc, id: :desc)
      @invoices = @invoices.where(patient_id: Patient.where(account: clinic_account).find(params[:patient_id]).id) if params[:patient_id].present?
      @invoices = @invoices.where("identifier LIKE ?", "%#{PatientInvoice.sanitize_sql_like(params[:q].to_s)}%") if params[:q].present?
      @invoices = @invoices.to_a.select { |invoice| params[:status].blank? || invoice.display_status == params[:status] }
      if request.format.csv?
        csv = CSV.generate do |out|
          out << %w[invoice patient_identifier date due currency charges cash_received balance status]
          @invoices.each { |invoice| out << [invoice.identifier, invoice.patient.identifier, invoice.invoice_date, invoice.due_date, invoice.currency, invoice.total.to_s("F"), invoice.cash_received.to_s, invoice.balance.to_s, invoice.display_status] }
        end
        send_data csv, type: "text/csv", filename: "clinic-invoices.csv"
      end
    end
    def show
      @invoice = records.find(params[:id])
      @services = ClinicService.where(account: clinic_account, active: true, currency: @invoice.currency).where(effective_date: ..Date.current).order(:name)
    end
    def issue
      invoice = records.find(params[:id])
      ClinicBilling.issue!(invoice, actor: current_user, reason: params[:reason])
      redirect_to patient_patient_invoice_path(invoice), notice: "Invoice issued; pricing is now preserved.", status: :see_other
    rescue ClinicBilling::Invalid, ActiveRecord::RecordInvalid => error
      redirect_to patient_patient_invoice_path(invoice), alert: error.message, status: :see_other
    end
    def void
      invoice = records.find(params[:id])
      invoice.with_lock do
        invoice.update!(status: "void", voided_at: Time.current, financial_actor: current_user, financial_reason: params[:reason])
      end
      redirect_to patient_patient_invoice_path(invoice), notice: "Invoice voided; history retained.", status: :see_other
    rescue ActiveRecord::RecordInvalid => error
      redirect_to patient_patient_invoice_path(invoice), alert: error.message, status: :see_other
    end
    private
    def load_definition
      @record_class = PatientInvoice
      @fields = { patient_id: Patient, appointment_id: Appointment, consultation_id: Consultation, currency: :currency,
        invoice_date: :date, due_date: :date, discount: :text, tax_rate: :text, patient_notes: :optional_textarea, internal_notes: :optional_textarea }
      @collection_path = "/patient/patient_invoices"
    end
    def record_params
      super.merge(financial_actor: current_user, financial_reason: params.dig(:patient_invoice, :financial_reason)).tap do |data|
        data[:recorder] = current_user if action_name == "create"
      end
    end
  end
end
