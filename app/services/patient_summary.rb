class PatientSummary
  attr_reader :rows
  def initialize(patient, measurement_types: PatientMeasurements.types)
    @patient = patient
    @rows = patient.patient_observations.current.calculable.where(measurement_type: measurement_types).order(:observed_at, :id).to_a
  end

  def observations(type)
    rows.select { |row| row.measurement_type == type && row.numeric_value }
  end

  def values(type)
    observations(type).map(&:numeric_value)
  end

  def latest(type)
    values(type).last
  end

  def average(numbers)
    numbers.sum / numbers.size if numbers.any?
  end

  def pair(first, second)
    observations(first).reverse_each do |a|
      b = observations(second).reverse.find { |candidate| candidate.observed_at == a.observed_at && candidate.consultation_id == a.consultation_id && candidate.source == a.source }
      return [a.numeric_value, b.numeric_value] if b
    end
    nil
  end

  def statistics(type)
    entries = observations(type)
    numbers = entries.map(&:numeric_value)
    return { count: 0 } if numbers.empty?
    change = numbers.last - numbers.first if numbers.size >= 2
    mean = average(numbers)
    { count: numbers.size, average: mean, minimum: numbers.min, maximum: numbers.max,
      standard_deviation: (numbers.sum { |n| (n - mean)**2 } / numbers.size).sqrt(16),
      change: change, percentage_change: (change / numbers.first * 100 if change && numbers.first.nonzero?),
      baseline_id: entries.first.id, current_id: entries.last.id, baseline_at: entries.first.observed_at, current_at: entries.last.observed_at,
      unit: entries.last.normalized_unit }
  end

  def calculations
    weights = values("weight")
    change = weights.last - weights.first if weights.size >= 2
    height = latest("height")
    pressure = pair("systolic_bp", "diastolic_bp")
    pressure = nil if pressure && pressure[0] < pressure[1]
    hba = values("hba1c")
    lipids = pair("total_cholesterol", "hdl_cholesterol")
    ldl = pair("ldl_cholesterol", "hdl_cholesterol")
    waist = latest("waist_circumference")
    hip = latest("hip_circumference")
    {
      "Age (years)" => @patient.age,
      "BMI (kg/m²)" => (weights.last / (height / 100)**2 if height&.positive? && weights.any?),
      "Weight change (kg)" => change,
      "Weight change (%)" => (change / weights.first * 100 if change && weights.first.nonzero?),
      "Mean arterial pressure estimate (mmHg)" => ((pressure[0] + 2 * pressure[1]) / 3 if pressure),
      "Pulse pressure (mmHg)" => (pressure[0] - pressure[1] if pressure),
      "Average systolic BP (mmHg)" => average(values("systolic_bp")),
      "Average diastolic BP (mmHg)" => average(values("diastolic_bp")),
      "HbA1c change (percentage points)" => (hba.last - hba.first if hba.size >= 2),
      "Average recorded glucose (mg/dL)" => average(values("fasting_glucose") + values("random_glucose") + values("postprandial_glucose")),
      "Waist-to-hip ratio" => (waist / hip if waist && hip&.positive?),
      "Waist-to-height ratio" => (waist / height if waist && height&.positive?),
      "Non-HDL cholesterol (mg/dL)" => (lipids[0] - lipids[1] if lipids && lipids[0] >= lipids[1]),
      "Total-to-HDL cholesterol ratio" => (lipids[0] / lipids[1] if lipids && lipids[1].positive?),
      "LDL-to-HDL cholesterol ratio" => (ldl[0] / ldl[1] if ldl && ldl[1].positive?)
    }
  end
end
