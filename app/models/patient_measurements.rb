# Catalog units are storage units; no implicit conversions or clinical interpretation.
module PatientMeasurements
  VITAL_TYPES = %w[height weight systolic_bp diastolic_bp heart_rate respiratory_rate oxygen_saturation temperature pain_score].freeze
  NUMERIC = {
    "height" => ["cm", 1, 300], "weight" => ["kg", 0.1, 700],
    "systolic_bp" => ["mmHg", 1, 400], "diastolic_bp" => ["mmHg", 1, 300],
    "heart_rate" => ["beats/min", 1, 350], "respiratory_rate" => ["breaths/min", 1, 100],
    "oxygen_saturation" => ["%", 0, 100], "temperature" => ["°C", 20, 50], "pain_score" => ["0–10", 0, 10],
    "fasting_glucose" => ["mg/dL", 1, 2000], "random_glucose" => ["mg/dL", 1, 2000],
    "hba1c" => ["%", 1, 30], "total_cholesterol" => ["mg/dL", 1, 2000],
    "hdl_cholesterol" => ["mg/dL", 1, 500], "ldl_cholesterol" => ["mg/dL", 1, 1500],
    "triglycerides" => ["mg/dL", 1, 10000], "creatinine" => ["mg/dL", 0.01, 100],
    "hemoglobin" => ["g/dL", 0.1, 30], "urea" => ["mg/dL", 0.1, 1000],
    "sodium" => ["mmol/L", 1, 250], "potassium" => ["mmol/L", 0.1, 20],
    "platelets" => ["10^9/L", 0, 3000], "white_cell_count" => ["10^9/L", 0, 1000],
    "sleep_duration" => ["hours/day", 0, 24], "physical_activity" => ["minutes/week", 0, 10080]
  }.freeze
  TEXT = %w[smoking alcohol_consumption sleep_quality nutrition stress_level medication_adherence symptoms quality_of_life].freeze
  def self.unit(type)
    NUMERIC[type]&.first || ("reported" if TEXT.include?(type))
  end
  def self.types
    NUMERIC.keys + TEXT
  end
end
