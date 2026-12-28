class PatientFlowsheet
  class Invalid < StandardError; end
  LIFESTYLE_TYPES = %w[sleep_duration physical_activity daily_steps exercise_frequency stress_rating fatigue_level].freeze
  BODY_TYPES = %w[body_fat_percentage fat_mass lean_body_mass skeletal_muscle_mass total_body_water total_body_water_percentage visceral_fat visceral_fat_rating bone_mineral_content].freeze
  LAB_TYPES = (PatientMeasurements::NUMERIC.keys - PatientMeasurements::VITAL_TYPES - LIFESTYLE_TYPES - BODY_TYPES + %w[fasting_status]).freeze

  def self.types(section, clinical:)
    return PatientMeasurements::VITAL_TYPES unless clinical
    return LAB_TYPES if section == "results"
    PatientMeasurements.types - LAB_TYPES - ["flowsheet_note"]
  end

  def self.record(patient:, actor:, role:, section:, data:)
    membership = ClinicMembership.active.find_by(account: patient.account, user: actor)
    clinical = membership&.allows?(role, :observations)
    raise Invalid, "Observation permission required" unless clinical || membership&.allows?(role, :vital_signs)
    raise Invalid, "Results require clinical permission" if section == "results" && !clinical
    token = data.fetch("token", "")
    raise Invalid, "Invalid recording reference" unless token.match?(/\A[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\z/)
    allowed = types(section, clinical: clinical)
    settings = ClinicalMeasurementSetting.where(account: patient.account).index_by(&:measurement_type)
    entries = data.fetch("entries", {})
    raise Invalid, "Choose supported observation rows" unless entries.is_a?(Hash) && (entries.keys - allowed).empty?
    entries = entries.select { |_, row| row.is_a?(Hash) && row["value"].to_s.strip.present? }
    raise Invalid, "This measurement is unavailable for routine recording" if entries.keys.any? { |type| settings[type]&.available == false }
    notes = data["notes"].to_s.strip
    raise Invalid, "Enter an observation before saving" if entries.empty? && (notes.blank? || !clinical)
    raise Invalid, "Notes are limited to 2000 characters" if notes.length > 2000
    observed_at = Time.zone.iso8601(data.fetch("observed_at").to_s)
    raise Invalid, "Observation time cannot be in the future" if observed_at > Time.current
    fingerprint = Digest::SHA256.hexdigest([actor.id, role, section, data.except("token")].to_json)
    patient.with_lock do
      audit = AuditLog.where(auditable: patient, action: "patient_flowsheet_recorded").where("details LIKE ?", "%#{token}%").first
      if audit
        raise Invalid, "This recording reference was used with different values" unless audit.parsed_details["fingerprint"] == fingerprint
        return patient.patient_observations.where(id: audit.parsed_details["observation_ids"]).to_a
      end
      records = entries.map do |type, row|
        unit = row["unit"].presence || settings[type]&.preferred_unit || PatientMeasurements.unit(type)
        interval = if clinical && PatientMeasurements::NUMERIC.key?(type)
          PatientReferenceRange.build(low: row["low"], high: row["high"], unit: unit, source: row["range_source"], confirmed: row["range_confirmed"])
        end
        if clinical && interval.nil? && row["use_practice_range"] == "1"
          setting = settings[type]
          unless setting&.reference_present? && setting.preferred_unit == unit && row["catalog_version"].to_s == setting.lock_version.to_s
            raise Invalid, "Reference settings changed or the selected unit differs; reload and confirm the source interval"
          end
          interval = setting.reference_snapshot
        end
        patient.patient_observations.create!(account: patient.account, recorder: actor, source: "clinic", measurement_type: type,
          collection_context: "clinical_grid:#{section}", value: row["value"].to_s.strip, unit: unit, observed_at: observed_at, notes: notes.presence, reference_interval: interval)
      end
      if entries.empty?
        records << patient.patient_observations.create!(account: patient.account, recorder: actor, source: "clinic", measurement_type: "flowsheet_note",
          collection_context: "clinical_grid:#{section}", value: notes, unit: PatientMeasurements.unit("flowsheet_note"), observed_at: observed_at)
      end
      AuditLog.record!(actor: actor, auditable: patient, action: "patient_flowsheet_recorded", details: { submission_token: token, fingerprint: fingerprint, observation_ids: records.map(&:id) })
      records
    end
  rescue ArgumentError, KeyError => error
    raise Invalid, error.message
  end
end
