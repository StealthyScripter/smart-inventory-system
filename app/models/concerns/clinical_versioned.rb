# A complete snapshot accompanies every material change in the same transaction.
module ClinicalVersioned
  extend ActiveSupport::Concern
  included do
    include AccountOwnedLink
    belongs_to :account
    belongs_to :patient
    account_owned_link :patient
    has_many :clinical_revisions, as: :record, dependent: :restrict_with_error
    attr_accessor :change_actor, :change_reason
    attr_readonly :account_id, :patient_id
    before_destroy { throw(:abort) }
    validate :clinical_change_authorized
    after_save :capture_clinical_version
  end

  def clinical_change_authorized
    self.class.columns.select { |column| column.type == :date }.each do |column|
      errors.add(column.name, "must be a valid date") if public_send("#{column.name}_before_type_cast").present? && public_send(column.name).nil?
    end
    membership = ClinicMembership.active.find_by(account_id: account_id, user_id: change_actor&.id)
    errors.add(:base, "An authorized physician must record changes") unless membership&.allows?("physician", :plans)
    errors.add(:change_reason, "is required for changes") if persisted? && change_reason.to_s.strip.length < 5
    errors.add(:base, "Related record belongs to another patient") if respond_to?(:treatment_plan) && treatment_plan && treatment_plan.patient_id != patient_id
    errors.add(:base, "Encounter belongs to another patient") if respond_to?(:consultation) && consultation && consultation.patient_id != patient_id
  end

  def capture_clinical_version
    return if saved_changes.empty?
    clinical_revisions.create!(account: account, patient: patient, actor: change_actor, version: lock_version,
      snapshot: attributes.to_json, reason: change_reason.presence || "Initial record")
    if is_a?(TreatmentGoal) || is_a?(TreatmentActivity)
      treatment_plan.with_lock do
        treatment_plan.update!(updated_at: Time.current, change_actor: change_actor,
          change_reason: "#{self.class.model_name.human} ##{id} changed")
      end
    end
  end

  def released_to_patient?
    release = ClinicalRelease.where(record: self).order(:id).last
    release&.decision == "released" && release.record_version == lock_version
  end
end
