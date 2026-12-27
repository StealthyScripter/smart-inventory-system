module PatientWorkspaceHelper
  CHART_LABELS = { "information" => "Patient information", "flowsheets" => "Flowsheets", "results" => "Results", "mar" => "MAR", "notes" => "Notes", "visits" => "Visits", "prevention" => "Prevention" }.freeze
  def chart_patient
    return nil if controller_name.in?(%w[dashboard reports analytics profiles measurement_catalog])
    return @workspace_chart_patient if defined?(@workspace_chart_patient)
    candidate = @patient || (@record if @record.is_a?(Patient)) || @record&.try(:patient) || @plan&.patient || @medication&.patient || @observation&.patient
    candidate ||= Patient.where(account: clinic_account).find(params[:patient_id]) if params[:patient_id].present?
    @workspace_chart_patient = candidate&.persisted? ? Patient.where(account: clinic_account).find(candidate.id) : nil
  end

  def chart_tabs
    PatientPortal::ChartsController::SECTIONS.filter_map do |section, permission|
      next unless clinic_can?(permission) || (section == "flowsheets" && clinic_can?(:observations))
      [CHART_LABELS.fetch(section), patient_chart_path(chart_patient, section: section)]
    end
  end

  def chart_active_section
    return @section if @section.present?
    return "mar" if controller_name == "medication_records"
    return "flowsheets" if controller_name == "observations"
    return "visits" if controller_name.in?(%w[appointments intakes reception])
    return "notes" if controller_name.in?(%w[consultations treatment_plans treatment_goals treatment_activities])
    "information"
  end

  def observation_value(record)
    range = PatientReferenceRange.for(record)
    flag = range&.fetch(:flag)
    label = flag == :high ? "Above reference range" : flag == :low ? "Below reference range" : nil
    title = range ? "#{range[:low].to_s('F')}–#{range[:high].to_s('F')} #{range[:unit]} · #{range[:source]} · Patient/result-specific" : "Reference range unavailable"
    content_tag(:span, class: ("observation-abnormal" if label), title: title) do
      safe_join([record.value, (content_tag(:span, flag == :high ? " ↑" : " ↓", aria: { hidden: true }) if label), (content_tag(:span, " #{label}", class: "sr-only") if label)].compact)
    end
  end

  def observation_range(record)
    range = record && PatientReferenceRange.for(record)
    unless range
      return "#{record.reference_interval} (applicability unconfirmed)" if record&.reference_interval.present?
      return "Reference unavailable"
    end
    "#{range[:low].to_s('F')}–#{range[:high].to_s('F')} #{range[:unit]} · #{range[:source]}"
  end

  def flowsheet_groups(types)
    { "Vital signs" => types & PatientMeasurements::VITAL_TYPES,
      "Assessments and patient-reported information" => (types & (PatientMeasurements::TEXT + PatientMeasurements::CATEGORIES.keys + PatientMeasurements::STRUCTURED + PatientMeasurements::BOOLEAN)) - PatientFlowsheet::LAB_TYPES,
      "Laboratory results" => types & PatientFlowsheet::LAB_TYPES,
      "Other tracked observations" => types - PatientMeasurements::VITAL_TYPES - PatientMeasurements::TEXT - PatientMeasurements::CATEGORIES.keys - PatientMeasurements::STRUCTURED - PatientMeasurements::BOOLEAN - PatientFlowsheet::LAB_TYPES }.reject { |_, entries| entries.empty? }
  end

  def care_navigation_link(label, path, group:)
    active = case group
    when :home then request.path == patient_care_root_path
    when :notifications then request.path == patient_care_notifications_path
    when :record then controller_name.in?(%w[records observations treatments])
    when :appointments then controller_name == "appointments"
    when :profile then controller_name.in?(%w[profiles identities billing])
    end
    link_to workspace_navigation_label(label), path, aria: { current: ("page" if active) }
  end

  def patient_status_class(status)
    color = case status
    when "completed", "active", "verified" then "green"
    when "requested", "checked_in", "draft" then "amber"
    when "cancelled", "no_show", "rejected" then "red"
    else "blue"
    end
    "badge badge-#{color}"
  end

  def patient_workspace_label(role)
    { "physician" => "Provider", "administrator" => "Administrator", "receptionist" => "Administrator · Front desk access",
      "triage" => "Administrator · Vital signs access", "billing" => "Administrator · Billing access" }.fetch(role)
  end

  def workspace_navigation_label(label)
    icon, text = label.split("  ", 2)
    return label unless text
    safe_join([content_tag(:span, icon, class: "workspace-nav-icon", aria: { hidden: true }), text], " ")
  end

  def clinical_stamp(time)
    time.in_time_zone.strftime("%d %b %Y · %H:%M")
  end
end
