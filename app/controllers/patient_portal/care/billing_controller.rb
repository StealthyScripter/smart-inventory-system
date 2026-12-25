module PatientPortal
  module Care
    class BillingController < BaseController
      def index
        @invoices = care_patient.patient_invoices.where(status: %w[issued void]).order(invoice_date: :desc)
      end
      def show
        @invoice = care_patient.patient_invoices.where(status: %w[issued void]).find(params[:id])
      end
    end
  end
end
