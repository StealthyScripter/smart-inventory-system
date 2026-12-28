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
    return base_flowsheet_groups(types) unless (@recording || @catalog_configuration) && @catalog_settings
    defaults = base_flowsheet_groups(types).flat_map { |group, entries| entries.map { |type| [type, group] } }.to_h
    types.group_by { |type| @catalog_settings[type]&.category || defaults.fetch(type) }
  end

  def measurement_label(type)
    @catalog_settings&.[](type)&.display_name || type.humanize
  end

  def base_flowsheet_groups(types)
    groups = {
      "Vital Signs" => PatientMeasurements::VITAL_TYPES,
      "Assessment" => PatientMeasurements::TEXT + PatientMeasurements::CATEGORIES.keys + PatientMeasurements::STRUCTURED,
      "Blood count" => %w[hemoglobin platelets white_cell_count red_cell_count hematocrit mean_corpuscular_volume mean_corpuscular_hemoglobin mean_corpuscular_hemoglobin_concentration red_cell_distribution_width neutrophil_count neutrophil_percentage lymphocyte_count lymphocyte_percentage monocyte_count monocyte_percentage eosinophil_count eosinophil_percentage basophil_count basophil_percentage],
      "Glucose and metabolic results" => %w[fasting_glucose random_glucose postprandial_glucose hba1c fasting_insulin fasting_status],
      "Lipids" => %w[total_cholesterol hdl_cholesterol ldl_cholesterol triglycerides non_hdl_cholesterol apolipoprotein_a1 apolipoprotein_b lipoprotein_a],
      "Kidney function and electrolytes" => %w[creatinine urea blood_urea_nitrogen egfr_reported sodium potassium chloride bicarbonate calcium magnesium phosphate urine_albumin urine_creatinine urine_albumin_creatinine_ratio uric_acid],
      "Liver function" => %w[alt ast alp ggt total_bilirubin direct_bilirubin albumin total_protein globulin],
      "Other laboratory results" => PatientFlowsheet::LAB_TYPES,
      "Body measurements" => PatientFlowsheet::BODY_TYPES,
      "Lifestyle and wellbeing" => PatientFlowsheet::LIFESTYLE_TYPES
    }
    remaining = types.dup
    groups.transform_values do |members|
      rows = remaining & members
      remaining -= rows
      rows
    end.reject { |_, rows| rows.empty? }.tap do |result|
      result["Other recorded observations"] = remaining if remaining.any?
    end
  end

  def compact_observation_range(record)
    range = record && PatientReferenceRange.for(record)
    return "Unconfirmed source interval" if !range && record&.reference_interval.present?
    return unless range
    "Latest sample: #{range[:low].to_s('F')}–#{range[:high].to_s('F')} #{range[:unit]}"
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
