# A source-supplied interval belongs to one patient/result, never a universal rule.
class PatientReferenceRange
  def self.build(low:, high:, unit:, source:, confirmed:)
    return if [low, high, source].all?(&:blank?)
    raise ArgumentError, "Confirm the source range applies to this patient, sample, age, sex and clinical context" unless confirmed == "1"
    first, last = [low, high].map { |value| BigDecimal(value.to_s, exception: false) }
    unless first&.finite? && last&.finite? && first <= last && source.to_s.strip.present? && source.to_s.length <= 60
      raise ArgumentError, "Enter ordered finite reference bounds and a source of at most 60 characters"
    end
    JSON.generate(l: first.to_s("F"), h: last.to_s("F"), u: unit, s: source.to_s.strip, c: "patient_result")
  end

  def self.for(observation)
    data = JSON.parse(observation.reference_interval.to_s)
    return unless data.is_a?(Hash) && data["c"] == "patient_result" && data["u"] == observation.original_unit && data["s"].is_a?(String) && data["s"].present?
    return unless PatientMeasurements::NUMERIC.key?(observation.measurement_type)
    return unless PatientMeasurements.units(observation.measurement_type).include?(observation.original_unit)
    low, high, value = [data["l"], data["h"], observation.original_value].map { |v| BigDecimal(v.to_s, exception: false) }
    return unless [low, high, value].all? { |n| n&.finite? } && low <= high
    { low: low, high: high, unit: data["u"], source: data["s"], flag: value < low ? :low : value > high ? :high : :within }
  rescue JSON::ParserError, TypeError
    nil
  end
end
