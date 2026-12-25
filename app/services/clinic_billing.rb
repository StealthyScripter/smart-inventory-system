class ClinicBilling
  class Invalid < StandardError; end
  def self.issue!(invoice, actor:, reason:)
    invoice.with_lock do
      raise Invalid, "Only drafts can be issued" unless invoice.status == "draft"
      lines = invoice.patient_invoice_lines.reload
      raise Invalid, "Add at least one valid line" if lines.empty?
      subtotal = lines.sum(&:amount)
      raise Invalid, "Discount exceeds charges" if invoice.discount > subtotal
      net = subtotal - invoice.discount
      tax = (net * invoice.tax_rate / 100).round(2, BigDecimal::ROUND_HALF_UP)
      invoice.update!(status: "issued", subtotal: subtotal, tax_amount: tax, total: net + tax,
        issued_at: Time.current, issuing: true, financial_actor: actor, financial_reason: reason)
    end
    invoice
  end

  def self.post!(invoice, actor:, attributes:)
    invoice.with_lock do
      data = attributes.to_h.symbolize_keys
      original = invoice.patient_financial_entries.find(data[:reversal_of_id]) if data[:reversal_of_id].present?
      if data[:entry_type] == "reversal"
        raise Invalid, "Select an unreversed original transaction" unless original && original.entry_type != "reversal"
        data[:amount] = original.amount
      elsif original
        raise Invalid, "Only reversals may reference an earlier transaction"
      end
      entry = invoice.patient_financial_entries.new(data.merge(account: invoice.account, patient: invoice.patient, recorder: actor,
        currency: invoice.currency, posting_authorized: true))
      previous = PatientFinancialEntry.find_by(account: invoice.account, submission_token: entry.submission_token)
      if previous
        keys = %w[patient_invoice_id entry_type amount entry_date payment_method reference reason reversal_of_id]
        raise Invalid, "Submission token was reused with different details" unless keys.all? { |key| previous.public_send(key) == entry.public_send(key) }
        return previous
      end
      raise Invalid, "Transaction already reversed" if original && invoice.patient_financial_entries.exists?(reversal_of_id: original.id)
      raise Invalid, entry.errors.full_messages.join(". ") unless entry.valid?
      raise Invalid, "This entry exceeds the outstanding balance" if invoice.balance + entry.balance_effect < 0
      raise Invalid, "Refund exceeds net recorded payments" if invoice.cash_received + entry.cash_effect < 0
      entry.save!
      AuditLog.record!(actor: actor, auditable: entry, action: "clinic_financial_entry_recorded", details: { invoice_id: invoice.id, kind: entry.entry_type, reason: entry.reason })
      entry
    end
  end
end
