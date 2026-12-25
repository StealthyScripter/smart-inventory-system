module PatientPortal
  class InvoiceLinesController < BaseController
    before_action -> { require_clinic_permission(:billing) }
    def create
      invoice = PatientInvoice.where(account: clinic_account).find(params[:patient_invoice_id])
      invoice.with_lock do
        return head :conflict unless invoice.status == "draft"
        data = params.require(:patient_invoice_line).permit(:clinic_service_id, :description, :quantity, :unit_price)
        if data[:clinic_service_id].present?
          service = ClinicService.where(account: clinic_account, active: true, currency: invoice.currency).where(effective_date: ..Date.current).find(data[:clinic_service_id])
          data = data.merge(description: service.name, unit_price: service.price)
        end
        line = invoice.patient_invoice_lines.new(data)
        if line.save
          AuditLog.record!(actor: current_user, auditable: invoice, action: "clinic_invoice_line_added", details: { line_id: line.id, amount: line.amount })
          redirect_to patient_patient_invoice_path(invoice), notice: "Line added.", status: :see_other
        else
          redirect_to patient_patient_invoice_path(invoice), alert: line.errors.full_messages.join(". "), status: :see_other
        end
      end
    end
    def destroy
      line = PatientInvoiceLine.joins(:patient_invoice).where(patient_invoices: { account_id: clinic_account.id }).find(params[:id])
      invoice = line.patient_invoice
      invoice.with_lock do
        return head :conflict unless invoice.status == "draft"
        AuditLog.record!(actor: current_user, auditable: invoice, action: "clinic_draft_line_removed", details: line.attributes)
        line.destroy!
      end
      redirect_to patient_patient_invoice_path(invoice), notice: "Draft line removed.", status: :see_other
    end
  end
end
