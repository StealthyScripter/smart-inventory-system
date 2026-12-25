namespace :patient do
  desc "Explicitly restore administration-only access for an empty authorized legacy practice"
  task bootstrap_administrator: :environment do
    abort "Run only in a patient installation" unless ENV["APP_PRODUCT"] == "patient"
    account = Account.active.find(ENV.fetch("ACCOUNT_ID"))
    user = User.find_by!(email: ENV.fetch("STAFF_EMAIL"))
    membership = account.account_memberships.active.find_by!(user: user)
    abort "Existing practice ownership/administration is required" unless membership.role.in?(%w[owner admin manager])
    account.with_lock do
      grant = ClinicMembership.find_or_initialize_by(account: account, user: user)
      grant.roles = (Array(grant.roles) + ["administrator"]).uniq
      grant.active = true
      grant.activated_at ||= Time.current
      grant.save!
      AuditLog.record!(actor: user, auditable: grant, action: "legacy_clinic_administration_explicitly_restored")
    end
    puts "Practice administration restored. Clinical roles require explicit assignment."
  end
end
