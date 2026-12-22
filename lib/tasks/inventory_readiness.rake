namespace :inventory do
  desc "Report ownership and balance exceptions on an isolated inventory database"
  task readiness: :environment do
    abort "Use an isolated development or test copy" unless Rails.env.development? || Rails.env.test?

    puts JSON.pretty_generate(InventoryReadinessAudit.call)
  end
end
