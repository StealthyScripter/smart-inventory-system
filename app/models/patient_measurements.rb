# Units are explicit storage conventions, not clinical reference intervals.
# Conversion provenance is documented in docs/patient_measurements.md.
module PatientMeasurements
  VITAL_TYPES = %w[height weight systolic_bp diastolic_bp heart_rate respiratory_rate oxygen_saturation temperature waist_circumference hip_circumference pain_score pain_rating].freeze
  PATIENT_TYPES = (VITAL_TYPES & %w[weight systolic_bp diastolic_bp heart_rate pain_score pain_rating]) + %w[fasting_glucose random_glucose sleep_duration physical_activity daily_steps exercise_frequency symptoms medication_adherence medication_adherence_report medication_side_effects treatment_progress]
  NUMERIC = {
    "height" => ["cm", 1, 300], "weight" => ["kg", 0.1, 700],
    "systolic_bp" => ["mmHg", 1, 400], "diastolic_bp" => ["mmHg", 1, 300],
    "heart_rate" => ["beats/min", 1, 350], "respiratory_rate" => ["breaths/min", 1, 100],
    "oxygen_saturation" => ["%", 0, 100], "temperature" => ["°C", 20, 50],
    "pain_score" => ["0–10", 0, 10], "pain_rating" => ["0–10", 0, 10],
    "sleep_duration" => ["hours/day", 0, 24], "physical_activity" => ["minutes/week", 0, 10080],
    "fasting_glucose" => ["mg/dL", 1, 2000], "random_glucose" => ["mg/dL", 1, 2000],
    "hba1c" => ["%", 1, 30], "total_cholesterol" => ["mg/dL", 0, 10000],
    "hdl_cholesterol" => ["mg/dL", 0, 10000], "ldl_cholesterol" => ["mg/dL", 0, 10000],
    "triglycerides" => ["mg/dL", 0, 100000], "creatinine" => ["mg/dL", 0.01, 100],
    "hemoglobin" => ["g/dL", 0.1, 30], "urea" => ["mg/dL", 0, 10000],
    "sodium" => ["mmol/L", 0, 1000], "potassium" => ["mmol/L", 0, 1000],
    "platelets" => ["10^9/L", 0, 100000], "white_cell_count" => ["10^9/L", 0, 100000],
    "waist_circumference" => ["cm", 0, 1000000000000],
    "hip_circumference" => ["cm", 0, 1000000000000],
    "body_fat_percentage" => ["%", 0, 100],
    "fat_mass" => ["kg", 0, 1000000000000],
    "lean_body_mass" => ["kg", 0, 1000000000000],
    "skeletal_muscle_mass" => ["kg", 0, 1000000000000],
    "total_body_water" => ["L", 0, 1000000000000],
    "total_body_water_percentage" => ["%", 0, 100],
    "visceral_fat" => ["cm²", 0, 1000000000000],
    "visceral_fat_rating" => ["index", 0, 1000000000000],
    "bone_mineral_content" => ["g", 0, 1000000000000],
    "postprandial_glucose" => ["mg/dL", 0, 1000000000000],
    "fasting_insulin" => ["µIU/mL", 0, 1000000000000],
    "non_hdl_cholesterol" => ["mg/dL", 0, 1000000000000],
    "apolipoprotein_a1" => ["mg/dL", 0, 1000000000000],
    "apolipoprotein_b" => ["mg/dL", 0, 1000000000000],
    "lipoprotein_a" => ["mg/dL", 0, 1000000000000],
    "hs_crp" => ["mg/L", 0, 1000000000000],
    "blood_urea_nitrogen" => ["mg/dL", 0, 1000000000000],
    "egfr_reported" => ["mL/min/1.73m²", 0, 1000000000000],
    "chloride" => ["mmol/L", 0, 1000000000000],
    "bicarbonate" => ["mmol/L", 0, 1000000000000],
    "calcium" => ["mg/dL", 0, 1000000000000],
    "magnesium" => ["mg/dL", 0, 1000000000000],
    "phosphate" => ["mg/dL", 0, 1000000000000],
    "urine_albumin" => ["mg/L", 0, 1000000000000],
    "urine_creatinine" => ["mg/dL", 0, 1000000000000],
    "urine_albumin_creatinine_ratio" => ["mg/g", 0, 1000000000000],
    "alt" => ["U/L", 0, 1000000000000],
    "ast" => ["U/L", 0, 1000000000000],
    "alp" => ["U/L", 0, 1000000000000],
    "ggt" => ["U/L", 0, 1000000000000],
    "total_bilirubin" => ["mg/dL", 0, 1000000000000],
    "direct_bilirubin" => ["mg/dL", 0, 1000000000000],
    "albumin" => ["g/dL", 0, 1000000000000],
    "total_protein" => ["g/dL", 0, 1000000000000],
    "globulin" => ["g/dL", 0, 1000000000000],
    "red_cell_count" => ["10^12/L", 0, 1000000000000],
    "hematocrit" => ["%", 0, 100],
    "mean_corpuscular_volume" => ["fL", 0, 1000000000000],
    "mean_corpuscular_hemoglobin" => ["pg", 0, 1000000000000],
    "mean_corpuscular_hemoglobin_concentration" => ["g/dL", 0, 1000000000000],
    "red_cell_distribution_width" => ["%", 0, 100],
    "tsh" => ["mIU/L", 0, 1000000000000],
    "free_t3" => ["pmol/L", 0, 1000000000000],
    "free_t4" => ["pmol/L", 0, 1000000000000],
    "vitamin_d" => ["ng/mL", 0, 1000000000000],
    "vitamin_b12" => ["pg/mL", 0, 1000000000000],
    "folate" => ["ng/mL", 0, 1000000000000],
    "ferritin" => ["ng/mL", 0, 1000000000000],
    "serum_iron" => ["µg/dL", 0, 1000000000000],
    "total_iron_binding_capacity" => ["µg/dL", 0, 1000000000000],
    "transferrin_saturation" => ["%", 0, 100],
    "cortisol" => ["µg/dL", 0, 1000000000000],
    "testosterone" => ["ng/dL", 0, 1000000000000],
    "estradiol" => ["pg/mL", 0, 1000000000000],
    "crp" => ["mg/L", 0, 1000000000000],
    "esr" => ["mm/h", 0, 1000000000000],
    "uric_acid" => ["mg/dL", 0, 1000000000000],
    "daily_steps" => ["steps/day", 0, 1000000000000],
    "exercise_frequency" => ["sessions/week", 0, 1000000000000],
    "stress_rating" => ["0–10", 0, 10],
    "fatigue_level" => ["0–10", 0, 10],
    "neutrophil_count" => ["10^9/L", 0, 1000000000000],
    "neutrophil_percentage" => ["%", 0, 100],
    "lymphocyte_count" => ["10^9/L", 0, 1000000000000],
    "lymphocyte_percentage" => ["%", 0, 100],
    "monocyte_count" => ["10^9/L", 0, 1000000000000],
    "monocyte_percentage" => ["%", 0, 100],
    "eosinophil_count" => ["10^9/L", 0, 1000000000000],
    "eosinophil_percentage" => ["%", 0, 100],
    "basophil_count" => ["10^9/L", 0, 1000000000000],
    "basophil_percentage" => ["%", 0, 100]
  }.freeze
  TEXT = %w[flowsheet_note smoking alcohol_consumption sleep_quality nutrition stress_level medication_adherence symptoms quality_of_life medication_side_effects treatment_progress].freeze
  CATEGORIES = { "smoking_status" => %w[never former current unknown], "sleep_quality_rating" => %w[poor fair good restful not_reported] }.freeze
  ORDINAL = %w[pain_score pain_rating stress_rating fatigue_level].freeze
  BOOLEAN = %w[fasting_status].freeze
  STRUCTURED = %w[medication_adherence_report activity_log].freeze

  def self.types
    NUMERIC.keys + TEXT + CATEGORIES.keys + BOOLEAN + STRUCTURED
  end

  def self.unit(type)
    NUMERIC[type]&.first || ("reported" if TEXT.include?(type)) || ("category" if CATEGORIES.key?(type)) || ("boolean" if BOOLEAN.include?(type)) || ("JSON" if STRUCTURED.include?(type))
  end

  def self.kind(type)
    return "ordinal" if ORDINAL.include?(type)
    return "numeric" if NUMERIC.key?(type)
    return "categorical" if CATEGORIES.key?(type)
    return "boolean" if BOOLEAN.include?(type)
    return "structured" if STRUCTURED.include?(type)
    "text"
  end

  def self.units(type)
    base = unit(type)
    extras = case type
    when "height", "waist_circumference", "hip_circumference" then %w[m in]
    when "weight", "fat_mass", "lean_body_mass", "skeletal_muscle_mass" then %w[lb g]
    when "temperature" then ["°F"]
    when "sleep_duration" then ["minutes/day"]
    when "physical_activity" then ["minutes/day"]
    when "fasting_glucose", "random_glucose", "postprandial_glucose", "total_cholesterol", "hdl_cholesterol", "ldl_cholesterol", "triglycerides" then ["mmol/L"]
    when "hba1c" then ["mmol/mol"]
    when "fasting_insulin" then ["pmol/L"]
    else []
    end
    [base, *extras].compact
  end

  def self.normalize(type, raw_value, submitted_unit)
    raise ArgumentError, "Select a supported unit for this measurement" unless units(type).include?(submitted_unit)
    text = raw_value.to_s
    raise ArgumentError, "A value is required" if text.blank? || text.length > 2000
    unless NUMERIC.key?(type)
      if CATEGORIES.key?(type) && !CATEGORIES[type].include?(text)
        raise ArgumentError, "Choose a listed category"
      end
      raise ArgumentError, "Use true or false" if BOOLEAN.include?(type) && !%w[true false].include?(text)
      validate_structured!(type, text) if STRUCTURED.include?(type)
      return [text, unit(type), "recorded_v1"]
    end
    unless text.strip.match?(/\A[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d{1,3})?\z/)
      raise ArgumentError, "Value must be a finite number"
    end
    value = BigDecimal(text.strip, exception: false)
    raise ArgumentError, "Value must be a finite number within the entry limit" unless value&.finite? && value.abs <= 1_000_000_000_000
    method = "identity_v1"
    unless submitted_unit == unit(type)
      value, method = case submitted_unit
      when "lb" then [value * BigDecimal("0.45359237"), "NIST_lb_kg_v1"]
      when "g" then [value / 1000, "g_kg_v1"]
      when "in" then [value * BigDecimal("2.54"), "NIST_in_cm_v1"]
      when "m" then [value * 100, "m_cm_v1"]
      when "°F" then [(value - 32) * 5 / 9, "NIST_F_C_v1"]
      when "minutes/day" then [type == "sleep_duration" ? value / 60 : value * 7, "time_rate_v1"]
      when "mmol/L"
        factor = if %w[fasting_glucose random_glucose postprandial_glucose].include?(type)
          "0.0555"
        elsif type == "triglycerides"
          "0.0113"
        else
          "0.0259"
        end
        [value / BigDecimal(factor), "NIDDK_#{type}_#{factor}_v1"]
      when "mmol/mol" then [(value + BigDecimal("23.50")) / BigDecimal("10.93"), "NIDDK_hba1c_IFCC_NGSP_v1"]
      when "pmol/L" then [value / 6, "NIDDK_insulin_6_v1"]
      end
    end
    bounds = NUMERIC.fetch(type)
    raise ArgumentError, "Value must be between #{bounds[1]} and #{bounds[2]} #{unit(type)} after normalization" unless value.between?(bounds[1], bounds[2])
    if (ORDINAL + ["daily_steps"]).include?(type) && value.frac.nonzero?
      raise ArgumentError, "Use a whole-number rating or count"
    end
    [value.to_s("F"), unit(type), method]
  end

  def self.validate_structured!(type, text)
    value = JSON.parse(text)
    raise ArgumentError, "Use a JSON object with the documented fields" unless value.is_a?(Hash)
    if type == "medication_adherence_report"
      raise ArgumentError, "Use scheduled_doses, taken_doses, period_start and period_end" unless value.keys.sort == %w[period_end period_start scheduled_doses taken_doses]
      scheduled, taken = value.values_at("scheduled_doses", "taken_doses")
      raise ArgumentError, "Dose counts must be nonnegative whole counts, taken no greater than scheduled" unless [scheduled, taken].all? { |n| n.is_a?(Integer) && n >= 0 } && taken <= scheduled
      first, last = Date.iso8601(value["period_start"]), Date.iso8601(value["period_end"])
      raise ArgumentError, "Use an ordered reporting period ending no later than today" unless first <= last && last <= Date.current
    else
      raise ArgumentError, "Use activity, minutes and days" unless value.keys.sort == %w[activity days minutes]
      raise ArgumentError, "Supply an activity and valid duration/day count" unless value["activity"].is_a?(String) && value["activity"].present? && value["minutes"].is_a?(Numeric) && value["minutes"].between?(0, 10080) && value["days"].is_a?(Integer) && value["days"].between?(0, 7)
    end
  rescue JSON::ParserError, Date::Error, TypeError
    raise ArgumentError, "Use valid JSON and reporting dates"
  end
end
