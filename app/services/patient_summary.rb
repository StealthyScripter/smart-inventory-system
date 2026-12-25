class PatientSummary
  def initialize(patient, measurement_types: PatientMeasurements.types)
    @patient = patient
    @rows = patient.patient_observations.current.where(measurement_type: measurement_types).order(:observed_at, :id).to_a
  end

  def values(type)
    @rows.select { |row| row.measurement_type == type }.filter_map(&:numeric_value)
  end

  def latest(type)
    values(type).last
  end

  def average(numbers)
    numbers.sum / numbers.size if numbers.any?
  end

  def calculations
    weights = values("weight")
    change = weights.last - weights.first if weights.size >= 2
    height = latest("height")
    systolic = @rows.select { |r| r.measurement_type == "systolic_bp" }
    diastolic = @rows.select { |r| r.measurement_type == "diastolic_bp" }
    # Only pair blood pressure components recorded at the same observation time.
    pairs = systolic.filter_map do |s|
      d = diastolic.reverse.find { |r| r.observed_at == s.observed_at }
      [s.numeric_value, d.numeric_value] if d && s.numeric_value >= d.numeric_value
    end
    pair = pairs.last
    hba = values("hba1c")
    {
      "Age (years)" => @patient.age,
      "BMI (kg/m²)" => (weights.last / (height / 100)**2 if height && weights.any?),
      "Weight change (kg)" => change,
      "Weight change (%)" => (change / weights.first * 100 if change),
      "Mean arterial pressure (mmHg)" => ((pair[0] + 2 * pair[1]) / 3 if pair),
      "Pulse pressure (mmHg)" => (pair[0] - pair[1] if pair),
      "Average systolic BP (mmHg)" => average(values("systolic_bp")),
      "Average diastolic BP (mmHg)" => average(values("diastolic_bp")),
      "HbA1c change (percentage points)" => (hba.last - hba.first if hba.size >= 2),
      "Average recorded glucose (mg/dL)" => average(values("fasting_glucose") + values("random_glucose"))
    }
  end
end
