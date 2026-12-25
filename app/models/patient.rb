class Patient < ApplicationRecord
  belongs_to :account
  has_many :patient_invoices, dependent: :restrict_with_error
  has_many :treatment_plans, dependent: :restrict_with_error
  has_many :medication_records, dependent: :restrict_with_error
  has_many :appointments, dependent: :restrict_with_error
  has_many :consultations, dependent: :restrict_with_error
  has_many :patient_observations, dependent: :restrict_with_error
  before_validation :assign_identifier, on: :create
  attr_accessor :duplicate_acknowledged, :duplicate_reason
  before_validation do
    self.name = name.to_s.strip
    self.normalized_name = self.class.normalize_name(name)
    self.normalized_phone = phone.to_s.gsub(/\D/, "")
  end

  def self.normalize_name(value)
    value.to_s.unicode_normalize(:nfkc).downcase.gsub(/[^\p{L}\p{N}]/, "")
  end

  def potential_duplicates
    matches = self.class.where(account_id: account_id).where.not(id: id)
    normalized = self.class.normalize_name(name)
    phone_digits = phone.to_s.gsub(/\D/, "")
    matches.select do |candidate|
      same_name = self.class.normalize_name(candidate.name) == normalized && normalized.present?
      same_dob = date_of_birth.present? && candidate.date_of_birth == date_of_birth
      same_phone = phone_digits.present? && candidate.phone.to_s.gsub(/\D/, "") == phone_digits
      (same_name && (same_dob || same_phone)) || (same_dob && same_phone)
    end
  end
  validates :name, presence: true
  validates :identifier, presence: true, uniqueness: true
  attr_readonly :identifier, :account_id
  validate :duplicate_patient

  def age(on: Date.current)
    return unless date_of_birth && date_of_birth <= on
    on.year - date_of_birth.year - (([on.month, on.day] <=> [date_of_birth.month, date_of_birth.day]) == -1 ? 1 : 0)
  end

  private

  def assign_identifier
    self.identifier ||= "PAT-#{SecureRandom.uuid}"
  end

  def duplicate_patient
    return if potential_duplicates.empty?
    unless ActiveModel::Type::Boolean.new.cast(duplicate_acknowledged) && duplicate_reason.to_s.strip.length >= 10
      errors.add(:base, "Possible duplicate patient. Review matching records; a distinct-patient acknowledgment and explanation of at least 10 characters are required.")
    end
  end
  validate do
    errors.add(:date_of_birth, "must be a valid date") if date_of_birth_before_type_cast.present? && date_of_birth.nil?
    errors.add(:date_of_birth, "cannot be in the future") if date_of_birth && date_of_birth > Date.current
  end
end
