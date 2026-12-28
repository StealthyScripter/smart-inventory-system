# Applied only by the Property and Patient workspaces, never Inventory.
module ApplicationLocalTime
  extend ActiveSupport::Concern
  included do
    around_action :use_application_local_time
  end

  private

  def use_application_local_time(&action)
    account = if current_user && respond_to?(:clinic_account, true)
      clinic_account
    elsif current_user && respond_to?(:property_account, true)
      property_account
    elsif current_user && respond_to?(:care_access, true)
      care_access&.account
    end
    configured = account.time_zone if account&.respond_to?(:time_zone)
    zone = configured.presence || "Africa/Nairobi"
    Time.use_zone(zone, &action)
  end
end
