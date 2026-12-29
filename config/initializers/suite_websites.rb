require Rails.root.join("lib/suite_websites")

if SuiteWebsites.enabled?
  path = ENV.fetch("SUITE_WEBSITES_FILE")
  data = JSON.parse(File.read(path))
  configuration = SuiteWebsites::Configuration.new(root_domain: ENV.fetch("SUITE_ROOT_DOMAIN"), sites: data.fetch("sites"), product: ENV.fetch("APP_PRODUCT"))
  Rails.application.config.x.suite_websites = configuration
  Rails.application.config.hosts = configuration.sites.keys
  Rails.application.config.middleware.use SuiteWebsites::HostBoundary, configuration
  # Keep links on the current approved host; never widen the cookie domain.
  Rails.application.config.action_controller.default_url_options = { protocol: ("https" if Rails.env.production?) }.compact
end
