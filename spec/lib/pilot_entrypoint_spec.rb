require "rails_helper"
require "open3"
require "tmpdir"
require "json"
require "uri"

RSpec.describe "Pilot container secret configuration" do
  def run_entrypoint(password: "fictional+# space", host: "db", omit_key: false)
    Dir.mktmpdir("pilot-secret-spec") do |dir|
      key = File.join(dir, "key")
      db = File.join(dir, "database")
      File.write(key, omit_key ? "" : "a" * 128)
      File.write(db, "#{password}\n")
      env = { "SECRET_KEY_BASE_FILE" => key, "PILOT_DB_PASSWORD_FILE" => db, "APP_DATABASE_USER" => "fictional_app", "PGHOST" => host, "PGPORT" => "5432", "RAILS_MASTER_KEY_FILE" => nil, "SMTP_PASSWORD_FILE" => nil }
      command = 'puts JSON.generate(ENV.slice("DATABASE_URL", "CACHE_DATABASE_URL", "QUEUE_DATABASE_URL", "CABLE_DATABASE_URL", "PILOT_DB_PASSWORD", "SECRET_KEY_BASE"))'
      Open3.capture3(env, RbConfig.ruby, Rails.root.join("bin/pilot-entrypoint").to_s, RbConfig.ruby, "-rjson", "-e", command)
    end
  end

  it "loads mounted secrets and creates four distinct PostgreSQL connections without exposing an extra password variable" do
    output, error, status = run_entrypoint
    expect(status).to be_success, error
    values = JSON.parse(output)
    expect(values.fetch("SECRET_KEY_BASE")).to eq("a" * 128)
    expect(values).not_to have_key("PILOT_DB_PASSWORD")
    urls = values.except("SECRET_KEY_BASE").values.map { |value| URI.parse(value) }
    expect(urls.map(&:path)).to eq(%w[/primary /cache /queue /cable])
    expect(urls.map(&:host).uniq).to eq(["db"])
    expect(urls.map { |url| URI.decode_www_form_component(url.password) }.uniq).to eq(["fictional+# space"])
  end

  it "preserves significant password whitespace rather than changing credentials" do
    output, error, status = run_entrypoint(password: " fictional ")
    expect(status).to be_success, error
    expect(URI.decode_www_form_component(URI.parse(JSON.parse(output).fetch("DATABASE_URL")).password)).to eq(" fictional ")
  end

  it "refuses missing secret material without printing its contents" do
    output, error, status = run_entrypoint(omit_key: true)
    expect(status).not_to be_success
    expect(output).to be_empty
    expect(error).to include("Missing required mounted secret: SECRET_KEY_BASE")
    expect(error).not_to include("fictional+# space")
  end

  it "rejects an invalid database hostname before executing the container command" do
    output, error, status = run_entrypoint(host: "db/other")
    expect(status).not_to be_success
    expect(output).to be_empty
    expect(error).to include("Invalid PostgreSQL hostname")
  end
end
