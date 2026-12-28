require "rails_helper"
require "open3"
require "tmpdir"

RSpec.describe "Pilot production configuration" do
  def boot_profile(changes = {}, command = 'puts "PILOT_BOOT_OK"')
    Dir.mktmpdir("pilot-profile-spec") do |dir|
      env = {
        "RAILS_ENV" => "production", "PILOT_DEPLOYMENT" => "1", "APP_PRODUCT" => "property",
        "APP_INSTANCE" => "fictional-test-property", "APP_HOST" => "property.pilot.example.test",
        "SECRET_KEY_BASE" => "x" * 128, "ACTIVE_STORAGE_ROOT" => dir, "ACTIVE_STORAGE_SERVICE" => "local",
        "SMTP_ADDRESS" => "localhost", "SMTP_DOMAIN" => "example.test", "MAIL_FROM" => "fictional@example.test",
        "SMTP_USERNAME" => nil, "SMTP_TLS_MODE" => "starttls", "RAILS_LOG_LEVEL" => "fatal"
      }
      %w[DATABASE_URL CACHE_DATABASE_URL QUEUE_DATABASE_URL CABLE_DATABASE_URL].zip(%w[primary cache queue cable]).each do |name, database|
        env[name] = "postgresql://unused@127.0.0.1:1/#{database}?connect_timeout=1"
      end
      Open3.capture3(env.merge(changes), RbConfig.ruby, Rails.root.join("bin/rails").to_s, "runner", command)
    end
  end

  it "reserves enough worker database connections for job threads and Solid Queue overhead" do
    compose = YAML.safe_load_file(Rails.root.join("deploy/pilot/compose.yml"), aliases: true)
    queues = YAML.safe_load(ERB.new(Rails.root.join("config/queue.yml").read).result, aliases: true)
    worker_threads = queues.fetch("production").fetch("workers").first.fetch("threads")
    worker_pool = compose.fetch("services").fetch("worker").fetch("environment").fetch("RAILS_MAX_THREADS").to_i
    expect(worker_pool).to be >= worker_threads + 2
    expect(compose.fetch("services").fetch("web").fetch("environment").fetch("RAILS_MAX_THREADS")).to eq("3")
  end

  it "rejects missing PostgreSQL configuration before database access" do
    output, error, status = boot_profile("QUEUE_DATABASE_URL" => nil)
    expect(status).not_to be_success
    expect(output + error).to include("Missing pilot configuration: QUEUE_DATABASE_URL")
    expect(output).not_to include("PILOT_BOOT_OK")
  end

  it "does not disclose credentials through malformed-URL exception causes" do
    output, error, status = boot_profile("QUEUE_DATABASE_URL" => "postgresql://fake:DO_NOT_LEAK@bad host/queue")
    expect(status).not_to be_success
    expect(output + error).to include("Invalid QUEUE_DATABASE_URL (value withheld)")
    expect(output + error).not_to include("DO_NOT_LEAK")
  end

  it "sets private cookies and rejects the unsupported anonymous direct-upload endpoint without touching a database" do
    script = <<~'SCRIPT'
      require "nokogiri"
      client = ActionDispatch::Integration::Session.new(Rails.application)
      client.host!(ENV.fetch("APP_HOST")); client.https!
      client.get("/property/sign_in")
      raise "Login form failed" unless client.response.status == 200
      cookie = Array(client.response.headers["Set-Cookie"]).join(";").downcase
      raise "Cookie policy failed" unless cookie.include?("secure") && cookie.include?("httponly") && cookie.include?("samesite=lax") && !cookie.match?(/(?:^|;)\s*domain=/)
      token = Nokogiri::HTML(client.response.body).at_css('meta[name="csrf-token"]')["content"]
      client.post("/rails/active_storage/direct_uploads", params: { authenticity_token: token, blob: { filename: "fictional.txt", byte_size: 1, checksum: "fictional", content_type: "text/plain" } }, headers: { "Origin" => "https://#{ENV.fetch('APP_HOST')}" })
      raise "Anonymous direct upload allowed" unless client.response.status == 404
      client.host!("untrusted.example.test"); client.get("/up")
      raise "Unexpected host allowed" unless client.response.status == 403
      raise "Job arguments may leak" if Rails.application.config.active_job.log_arguments
      puts "PILOT_SECURITY_OK"
    SCRIPT
    output, error, status = boot_profile({}, script)
    expect(status).to be_success, error
    expect(output).to include("PILOT_SECURITY_OK")
  end
end
