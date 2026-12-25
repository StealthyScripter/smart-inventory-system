namespace :property do
  desc "Explicitly restore manager access for an authorized empty legacy Property workspace"
  task bootstrap_manager: :environment do
    abort "Use only a Property installation" unless ENV["APP_PRODUCT"] == "property"
    account = Account.active.find(ENV.fetch("ACCOUNT_ID"))
    user = User.find_by!(email: ENV.fetch("MANAGER_EMAIL"))
    abort "An active legacy owner/admin/manager relationship is required" unless account.account_memberships.active.where(user: user, role: %w[owner admin manager]).exists?
    account.with_lock do
      grant = PropertyMembership.find_or_initialize_by(account: account, user: user)
      grant.assign_attributes(active: true, activated_at: Time.current)
      grant.save!
      AuditLog.record!(actor: user, auditable: grant, action: "property_manager_explicitly_bootstrapped")
    end
    puts "Explicit Property Manager access recorded. No Tenant or other application role was added."
  end
end
