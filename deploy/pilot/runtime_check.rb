# Explicit, non-mutating operator verification inside the production image.
require "nokogiri"
raise "Use the production pilot profile" unless Rails.env.production? && ENV["PILOT_DEPLOYMENT"] == "1"
local = ENV["PILOT_LOCALHOST_HTTP"] == "1"
raise "Local profile hostname mismatch" if local && ENV["APP_HOST"] != "localhost"
raise "HTTPS enforcement disabled" unless Rails.application.config.force_ssl
raise "CSRF origin protection disabled" unless ActionController::Base.forgery_protection_origin_check
raise "CSRF token protection disabled" unless ActionController::Base.allow_forgery_protection
options = Rails.application.config.session_options
raise "Unsafe cookie configuration" unless options[:secure] && options[:httponly] && options[:same_site] == :lax && options[:domain].nil?
raise "Cookie namespace mismatch" unless options[:key].include?(ENV.fetch("APP_INSTANCE"))
raise "Unexpected HTTP cookie exception" unless ActionDispatch::Cookies::CookieJar.always_write_cookie == local
product = ENV.fetch("APP_PRODUCT")
Time.find_zone!(ENV.fetch("INVENTORY_TIME_ZONE", "Africa/Nairobi")) if product == "inventory"
path = { "inventory" => "/merchants/sign_in", "property" => "/property/sign_in", "patient" => "/patient/sign_in" }.fetch(product)
client = ActionDispatch::Integration::Session.new(Rails.application)
host = ENV.fetch("APP_HOST") + (local ? ":#{ENV.fetch('APP_PORT')}" : "")
client.host!(host)
client.https! unless local
client.get(path)
raise "Sign-in presentation failed" unless client.response.status == 200
cookie = Array(client.response.headers["Set-Cookie"]).join(";").downcase
raise "Secure cookie not emitted" unless cookie.include?("secure") && cookie.include?("httponly") && cookie.include?("samesite=lax") && !cookie.match?(/(?:^|;)\s*domain=/)
token = Nokogiri::HTML(client.response.body).at_css('meta[name="csrf-token"]')&.[]("content")
raise "Missing CSRF token" unless token
client.post(path, params: { authenticity_token: token }, headers: { "Origin" => "https://unassigned.invalid" })
raise "Cross-origin request accepted" unless client.response.status == 422
client.post(path, params: { authenticity_token: "invalid" }, headers: { "Origin" => "#{local ? 'http' : 'https'}://#{host}" })
raise "Invalid CSRF token accepted" unless client.response.status == 422
puts "PASS production #{product}: secure host-only instance cookies, mandatory CSRF token/origin checks and #{local ? 'explicit literal-localhost HTTP' : 'public HTTPS'} configuration. No records changed."
