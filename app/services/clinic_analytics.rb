class ClinicAnalytics
  attr_reader :metrics, :definitions, :registrations, :appointment_volume, :ages, :providers, :finances, :from, :to
  def initialize(account, from:, to:, physician_id: nil, status: nil)
    @from, @to = from, to
    period = from.beginning_of_day..to.end_of_day
    all_patients = Patient.where(account: account)
    appointments = Appointment.where(account: account).where(starts_at: period)
    appointments = appointments.where(physician_id: physician_id) if physician_id.present?
    appointments = appointments.where(status: status) if status.present?
    visits = Consultation.where(account: account).current.where(occurred_at: period)
    visits = visits.where(author_id: physician_id) if physician_id.present?
    complete = visits.where(status: "completed")
    plans = TreatmentPlan.where(account: account)
    observations = PatientObservation.where(account: account).where(observed_at: period)
    @metrics = {
      "Total registered patients" => all_patients.count,
      "Active patients" => all_patients.where(active: true).count,
      "New registrations" => all_patients.where(created_at: period).count,
      "Unique patients seen" => complete.distinct.count(:patient_id),
      "Patients with upcoming appointments" => Appointment.where(account: account).where(starts_at: Time.current..).where.not(status: %w[cancelled completed no_show]).distinct.count(:patient_id),
      "Today's appointments" => appointments.where(starts_at: Time.current.all_day).count,
      "Appointment volume" => appointments.count,
      "Checked-in patients" => appointments.where.not(checked_in_at: nil).distinct.count(:patient_id),
      "Completed consultations" => complete.count,
      "Incomplete consultations" => visits.where(status: "draft").count,
      "Recorded observations" => observations.count,
      "Patients with historical measurements" => observations.distinct.count(:patient_id),
      "Active treatment plans" => plans.where(status: "active").count,
      "Completed treatment plans" => plans.where(status: "completed").count,
      "Overdue plan reviews" => plans.where(status: "active").where(review_date: ...Date.current).count,
      "Outstanding documentation tasks" => visits.where(status: "draft").count + TreatmentActivity.where(account: account, status: %w[pending in_progress]).count,
      "Provider utilization (%)" => nil,
      "Recognized revenue" => nil
    }
    Appointment::STATUSES.each { |state| @metrics["#{state.humanize} appointments"] = appointments.where(status: state).count }
    count = appointments.count
    { "Completion rate (%)" => "completed", "Cancellation rate (%)" => "cancelled", "No-show rate (%)" => "no_show" }.each do |label, state|
      @metrics[label] = count.positive? ? BigDecimal(appointments.where(status: state).count.to_s) * 100 / count : nil
    end
    wait = []
    duration = []
    complete.includes(:appointment).each do |visit|
      if visit.started_at && visit.appointment&.checked_in_at && visit.started_at >= visit.appointment.checked_in_at
        wait << (visit.started_at - visit.appointment.checked_in_at) / 60
      end
      duration << (visit.completed_at - visit.started_at) / 60 if visit.completed_at && visit.started_at && visit.completed_at >= visit.started_at
    end
    @metrics["Average waiting minutes"] = wait.sum / wait.size if wait.any?
    @metrics["Average consultation minutes"] = duration.sum / duration.size if duration.any?
    @metrics["Waiting-time samples"] = wait.size
    @metrics["Consultation-duration samples"] = duration.size
    @metrics["Average waiting minutes"] ||= nil
    @metrics["Average consultation minutes"] ||= nil
    @registrations = all_patients.where(created_at: period).group_by { |p| p.created_at.to_date }.transform_values(&:size)
    @appointment_volume = appointments.group_by { |a| a.starts_at.to_date }.transform_values(&:size)
    @ages = { "0–17" => 0, "18–39" => 0, "40–64" => 0, "65+" => 0, "Unknown" => 0 }
    all_patients.each do |patient|
      age = patient.age
      band = age.nil? ? "Unknown" : age < 18 ? "0–17" : age < 40 ? "18–39" : age < 65 ? "40–64" : "65+"
      @ages[band] += 1
    end
    @providers = appointments.includes(:physician).group_by { |a| a.physician&.full_name || a.practitioner.presence || "Unassigned" }.transform_values(&:size)
    issued = PatientInvoice.where(account: account, status: "issued").where(invoice_date: ..to)
    @finances = issued.group_by(&:currency).transform_values do |invoices|
      period_invoices = invoices.select { |i| i.invoice_date >= from }
      entries = PatientFinancialEntry.where(account: account, patient_invoice_id: invoices.map(&:id)).where(entry_date: period)
      balance_at = ->(invoice) { invoice.total + PatientFinancialEntry.where(patient_invoice_id: invoice.id).where(entry_date: ..to).sum(&:balance_effect) }
      aging = { "Not overdue" => 0, "1–30 days" => 0, "31–60 days" => 0, "61–90 days" => 0, "91+ days" => 0 }
      invoices.each do |invoice|
        days = (to - invoice.due_date).to_i
        key = days <= 0 ? "Not overdue" : days <= 30 ? "1–30 days" : days <= 60 ? "31–60 days" : days <= 90 ? "61–90 days" : "91+ days"
        aging[key] += balance_at.call(invoice)
      end
      charges = period_invoices.sum(&:total)
      cohort_cash = period_invoices.sum { |invoice| PatientFinancialEntry.where(patient_invoice_id: invoice.id).where(entry_date: ..to).sum(&:cash_effect) }
      { "Invoiced charges" => charges, "Payments received (gross)" => entries.where(entry_type: "payment").sum(:amount),
        "Refunds recorded (gross)" => entries.where(entry_type: "refund").sum(:amount), "Net cash including reversals" => entries.sum(&:cash_effect),
        "Credit adjustments" => entries.where(entry_type: "credit").sum(:amount), "Debit adjustments" => entries.where(entry_type: "debit").sum(:amount),
        "Outstanding balances as of end date" => invoices.sum { |invoice| balance_at.call(invoice) },
        "Unpaid invoices as of end date" => invoices.count { |invoice| balance_at.call(invoice).positive? },
        "Overdue invoices as of end date" => invoices.count { |invoice| invoice.due_date < to && balance_at.call(invoice).positive? },
        "Collection rate for invoice cohort (%)" => (cohort_cash / charges * 100 if charges.positive?), "aging" => aging }
    end
    @definitions = {
      "Period" => "Inclusive UTC #{from} through #{to}. Appointment status/provider filters apply to appointment metrics; provider also filters consultations. Patient registrations, demographic totals, observation/plan metrics and financials remain clinic-wide.",
      "Active patients" => "Patients explicitly marked active; not inferred from medical status or visit frequency.",
      "Rates" => "Each status count divided by all appointments matching period/provider/status filters (denominator #{count}); zero denominators are unavailable.",
      "Waiting and consultation time" => "Completed effective consultations with recorded ordered check-in/start/completion timestamps only. Missing inputs are excluded; sample counts are displayed.",
      "Provider utilization" => "Unavailable: no provider availability schedule is recorded. Workload is appointment count, not utilization.",
      "Workflow totals" => "Plan status and documentation/task backlog are current snapshots, not reconstructed historical states. Observations include historical corrections recorded in the observation period.",
      "Financial reporting" => "Charges use invoice date in the period; cash/refunds/adjustments use entry date. Aging and balances include invoices through the end date and entries dated through that date. Currency totals are separate. Collection rate uses net cash through end date against charges of invoices dated in the period. Reversals affect net cash/balances; gross event counts remain historical.",
      "Revenue" => "Recognized revenue is unavailable because no recognition policy or ledger is configured. Invoiced charges are not cash receipts or recognized revenue.",
      "Demographics" => "Age is as of today; unknown birth dates remain unknown. Provider distribution is filtered appointment workload, not a permanent patient-provider assignment. Upcoming appointments are a current clinic-wide snapshot."
    }
  end
end
