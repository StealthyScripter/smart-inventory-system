# Opt-in fail-closed profile for isolated organization/application pilot containers.
if Rails.env.production? && ENV["PILOT_DEPLOYMENT"] == "1"
  require "uri"
  product = ENV["APP_PRODUCT"]
  raise "Pilot APP_PRODUCT must select one MVP" unless %w[inventory property patient].include?(product)
  required = %w[APP_INSTANCE APP_HOST SECRET_KEY_BASE ACTIVE_STORAGE_ROOT DATABASE_URL CACHE_DATABASE_URL QUEUE_DATABASE_URL CABLE_DATABASE_URL SMTP_ADDRESS SMTP_DOMAIN MAIL_FROM]
  missing = required.select { |name| ENV[name].to_s.strip.empty? }
  raise "Missing pilot configuration: #{missing.join(', ')}" if missing.any?
  raise "Pilot APP_INSTANCE must be a deployment identifier" unless ENV["APP_INSTANCE"].match?(/\A[a-z0-9][a-z0-9_-]{1,62}\z/)
  raise "APP_HOST must be a bare DNS hostname" unless ENV["APP_HOST"].match?(/\A[a-z0-9](?:[a-z0-9.-]*[a-z0-9])?\z/) && (ENV["APP_HOST"].include?(".") || ENV["APP_HOST"] == "localhost")
  raise "Local HTTP requires literal localhost" if ENV["PILOT_LOCALHOST_HTTP"] == "1" && ENV["APP_HOST"] != "localhost"
  raise "Pilot SECRET_KEY_BASE must be independently generated" if ENV["SECRET_KEY_BASE"].length < 64
  raise "Pilot attachments must use a private absolute storage path" unless ENV["ACTIVE_STORAGE_ROOT"].start_with?("/") && !ENV["ACTIVE_STORAGE_ROOT"].start_with?("/rails/public")
  raise "Pilot uses durable local disk storage" unless ENV.fetch("ACTIVE_STORAGE_SERVICE", "local") == "local"
  raise "Configure SMTP TLS (starttls or tls)" unless %w[starttls tls].include?(ENV.fetch("SMTP_TLS_MODE", "starttls"))
  raise "SMTP_PASSWORD is required with SMTP_USERNAME" if ENV["SMTP_USERNAME"].present? && ENV["SMTP_PASSWORD"].blank?
  databases = %w[DATABASE_URL CACHE_DATABASE_URL QUEUE_DATABASE_URL CABLE_DATABASE_URL].map do |name|
    uri = URI.parse(ENV.fetch(name))
    raise "#{name} must select PostgreSQL" unless %w[postgres postgresql].include?(uri.scheme)
    raise "#{name} must name a database" if uri.path.to_s.delete_prefix("/").empty?
    [uri.host, uri.port, uri.path]
  rescue URI::InvalidURIError
    raise "Invalid #{name} (value withheld)", cause: nil
  end
  raise "Pilot primary/cache/queue/cable databases must be distinct" unless databases.uniq.length == 4
  # Existing MVP uploads use authorized multipart forms, never public direct-upload metadata.
  Rails.application.config.to_prepare do
    ActiveStorage::DirectUploadsController.before_action { head :not_found }
  end
  if ENV["PILOT_LOCALHOST_HTTP"] == "1"
    # Chrome treats literal localhost as trustworthy and accepts Secure cookies.
    # Rails otherwise omits those cookies on HTTP, preventing token/session continuity.
    # Only this explicit, localhost-authorized process may emit them; flags stay secure.
    ActionDispatch::Cookies::CookieJar.always_write_cookie = true
  end
  Rails.application.config.session_store :cookie_store, key: "_smart_#{ENV.fetch("APP_INSTANCE")}_session", assume_ssl: ENV["PILOT_LOCALHOST_HTTP"] == "1", secure: true, httponly: true, same_site: :lax, domain: nil, path: "/"
end
