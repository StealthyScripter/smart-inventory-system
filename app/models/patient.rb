class Patient < ApplicationRecord
  belongs_to :account
  has_many :appointments, dependent: :restrict_with_error
  has_many :consultations, dependent: :restrict_with_error
  has_many :patient_observations, dependent: :restrict_with_error
  before_validation :assign_identifier, on: :create
  before_validation { self.name = name.to_s.strip }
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
    return if name.blank?
    matches = self.class.where(account_id: account_id).where("LOWER(TRIM(name)) = ?", name.downcase).where.not(id: id)
    matches = matches.where(date_of_birth: date_of_birth) if date_of_birth
    matches = matches.where(phone: phone) if date_of_birth.blank? && phone.present?
    if (date_of_birth.present? || phone.present?) && matches.exists?
      errors.add(:base, "Possible duplicate patient: matching name and birth date or phone. Review existing patients before registering.")
    end
  end
  validate do
    errors.add(:date_of_birth, "must be a valid date") if date_of_birth_before_type_cast.present? && date_of_birth.nil?
    errors.add(:date_of_birth, "cannot be in the future") if date_of_birth && date_of_birth > Date.current
  end
end
