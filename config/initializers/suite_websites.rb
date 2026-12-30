require Rails.root.join("lib/suite_websites")

if SuiteWebsites.enabled?
  path = ENV.fetch("SUITE_WEBSITES_FILE")
  data = JSON.parse(File.read(path))
  local_site = ENV["SUITE_LOCAL_SITE"].presence
  raise "Local website alias requires explicit localhost HTTP profile" if local_site && !(ENV["PILOT_LOCALHOST_HTTP"] == "1" && ENV["APP_HOST"] == "localhost")
  configuration = SuiteWebsites::Configuration.new(root_domain: ENV.fetch("SUITE_ROOT_DOMAIN"), sites: data.fetch("sites"), product: ENV.fetch("APP_PRODUCT"), local_site: local_site)
  Rails.application.config.x.suite_websites = configuration
  Rails.application.config.hosts = local_site ? ["localhost"] : configuration.sites.keys
  Rails.application.config.middleware.use SuiteWebsites::HostBoundary, configuration
  # Keep links on the current approved host; never widen the cookie domain.
  Rails.application.config.action_controller.default_url_options = { protocol: (ENV["PILOT_LOCALHOST_HTTP"] == "1" ? "http" : "https" if Rails.env.production?) }.compact
end
