require "json"
require "uri"

# An operator-owned publication allowlist, not a tenancy or authorization model.
# Deliberately inactive in Inventory installations and when not configured.
module SuiteWebsites
  ENV_KEY = "smart_suite.website".freeze
  HOST = /\A[a-z0-9](?:[a-z0-9-]*[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]*[a-z0-9])?)+\z/
  KINDS = %w[company property_software patient_software property healthcare].freeze
  CONTENT_KEYS = %w[name introduction location email telephone hours headline amenities services photograph photograph_alt].freeze

  def self.enabled?
    %w[company property patient].include?(ENV["APP_PRODUCT"]) && ENV["SUITE_ROOT_DOMAIN"].present?
  end

  class Configuration
    attr_reader :root_domain, :sites, :product

    def initialize(root_domain:, sites:, product:, local_site: nil)
      @root_domain = root_domain.to_s.downcase
      @product = product
      raise ArgumentError, "Invalid SUITE_ROOT_DOMAIN" unless HOST.match?(@root_domain)
      @sites = sites.to_h.to_h do |prefix, attributes|
        host = prefix == "@" ? @root_domain : "#{prefix}.#{@root_domain}"
        raise ArgumentError, "Invalid website hostname" unless HOST.match?(host)
        site = attributes.to_h.stringify_keys
        kind = site.fetch("kind")
        raise ArgumentError, "Unsupported website kind" unless KINDS.include?(kind)
        public_host = { "company" => @root_domain, "property_software" => "smartproperty.#{@root_domain}", "patient_software" => "smartpatient.#{@root_domain}" }[kind]
        raise ArgumentError, "Website kind does not match its domain level" if public_host && host != public_host
        if %w[property healthcare].include?(kind)
          expected = kind == "property" ? "property" : "patient"
          raise ArgumentError, "Website belongs to another application" unless product == expected
          suffix = kind == "property" ? ".smartproperty.#{@root_domain}" : ".smartpatient.#{@root_domain}"
          raise ArgumentError, "Organization hostname must use its product domain" unless host.end_with?(suffix)
          raise ArgumentError, "An explicit account_id is required" unless site["account_id"].is_a?(Integer) && site["account_id"].positive?
          if kind == "property"
            raise ArgumentError, "An explicit property_id is required" unless site["property_id"].is_a?(Integer) && site["property_id"].positive?
          end
        end
        content = site.fetch("public", {}).to_h.stringify_keys
        raise ArgumentError, "Unknown public website field" unless (content.keys - CONTENT_KEYS).empty?
        content.each do |key, value|
          valid = %w[amenities services hours].include?(key) ? value.is_a?(Array) && value.all? { |item| item.is_a?(String) } : value.is_a?(String)
          raise ArgumentError, "Invalid public website content" unless valid
        end
        if content["photograph"].present?
          # Private Active Storage documents and arbitrary URLs are never public photographs.
          raise ArgumentError, "Use an explicitly published /suite-public/ photograph" unless content["photograph"].match?(%r{\A/suite-public/[a-zA-Z0-9_-]+\.(?:png|jpg|jpeg|webp)\z})
        end
        raise ArgumentError, "Invalid public email" if content["email"].present? && !URI::MailTo::EMAIL_REGEXP.match?(content["email"])
        raise ArgumentError, "Invalid public telephone" if content["telephone"].present? && !content["telephone"].match?(/\A[+0-9 ()-]{3,40}\z/)
        content.each_value { |value| value.freeze }
        [host, site.merge("public" => content.freeze).freeze]
      end
      if local_site.present?
        selected = @sites.fetch("#{local_site}.#{@root_domain}") { raise ArgumentError, "Local website must select an explicitly configured hostname" }
        raise ArgumentError, "Local website must select an organization/property" unless %w[property healthcare].include?(selected["kind"])
        @sites["localhost"] = selected
      end
      @sites.freeze
    end

    def resolve(host)
      sites[host.to_s.downcase]
    end
  end

  class HostBoundary
    def initialize(app, configuration)
      @app, @configuration = app, configuration
    end

    def call(env)
      request = ActionDispatch::Request.new(env)
      # The existing reverse proxy must preserve Host. A client-supplied
      # forwarded hostname must not select another otherwise assigned website.
      direct_host = (env["HTTP_HOST"].presence || env["SERVER_NAME"]).to_s.downcase.sub(/:\d+\z/, "")
      site = @configuration.resolve(direct_host) if request.host.downcase == direct_host
      return [404, { "content-type" => "text/plain", "cache-control" => "no-store" }, ["Website not found"]] unless site
      prefixes = ["/#{@configuration.product}", "/apps/#{@configuration.product}", "/assets/", "/suite-public/", "/rails/"]
      allowed_path = ["/", "/up", "/company", "/cable"].include?(request.path) || prefixes.any? do |prefix|
        prefix.end_with?("/") ? request.path.start_with?(prefix) : request.path == prefix || request.path.start_with?("#{prefix}/")
      end
      return [404, { "content-type" => "text/plain", "cache-control" => "no-store" }, ["Page not found"]] unless allowed_path
      env[ENV_KEY] = site
      @app.call(env)
    end
  end
end
