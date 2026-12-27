require "rails_helper"
RSpec.describe PatientReferenceRange do
  def observation(value:, interval:, unit: "kg")
    PatientObservation.new(measurement_type: "weight", original_value: value, original_unit: unit, reference_interval: interval)
  end
  it "classifies only the specific source interval in its original unit" do
    interval = described_class.build(low: "60", high: "80", unit: "kg", source: "Fictional patient-specific report", confirmed: "1")
    expect(described_class.for(observation(value: "81", interval: interval))[:flag]).to eq(:high)
    expect(described_class.for(observation(value: "59", interval: interval))[:flag]).to eq(:low)
    expect(described_class.for(observation(value: "60", interval: interval))[:flag]).to eq(:within)
    expect(described_class.for(observation(value: "80", interval: interval))[:flag]).to eq(:within)
    expect(described_class.for(observation(value: "81", interval: interval, unit: "lb"))).to be_nil
    expect(described_class.for(observation(value: "81", interval: "60–80"))).to be_nil
    expect(described_class.for(observation(value: "81", interval: "not supplied"))).to be_nil
    unknown = described_class.build(low: "60", high: "80", unit: "unknown", source: "Fictional", confirmed: "1")
    expect(described_class.for(observation(value: "81", interval: unknown, unit: "unknown"))).to be_nil
  end
  it "rejects invented applicability, invalid bounds and nonfinite numbers" do
    [["80", "60"], ["NaN", "80"], ["60", "Infinity"]].each do |low, high|
      expect { described_class.build(low: low, high: high, unit: "kg", source: "Fictional", confirmed: "1") }.to raise_error(ArgumentError)
    end
    expect { described_class.build(low: "60", high: "80", unit: "kg", source: "Fictional", confirmed: "0") }.to raise_error(ArgumentError)
  end
end
