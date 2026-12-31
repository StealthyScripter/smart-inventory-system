require "spec_helper"
require "open3"
require "tmpdir"
require "fileutils"

RSpec.describe "Pilot backup failure safety" do
  def exercise_backup(mode)
    Dir.mktmpdir("pilot-operator-spec") do |directory|
      binary = File.join(directory, "docker")
      File.write(binary, <<~'SH')
        #!/usr/bin/env bash
        set -eu
        printf '%s\n' "$*" >> "$PILOT_TEST_TRACE"
        case "$1" in
          compose)
            case "$*" in
              *'config --environment'*) cat "$PILOT_TEST_CONFIG" ;;
              *'start --wait --wait-timeout 120 db'*) [[ "$PILOT_TEST_MODE" != db_failure ]] || exit 19 ;;
              *'pg_dump'*) exit 17 ;;
            esac ;;
          ps)
            case "$*" in
              *'oneoff=True'*) [[ "$PILOT_TEST_MODE" != writer ]] || printf 'active-task\n' ;;
              *'oneoff=False'*) printf 'regular-web\n' ;;
            esac ;;
          inspect) printf 'sha256:previous-image\n' ;;
          image)
            [[ "$PILOT_TEST_MODE" != missing_postgres || "$*" != *smart-suite-postgres* ]] || exit 1
            case "$*" in
              *org.opencontainers.image.revision*)
                if [[ "$PILOT_TEST_MODE" = no_revision ]]; then printf 'unlabelled\n'; else printf 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\n'; fi ;;
              *) printf 'sha256:previous-image fixture-revision\n' ;;
            esac ;;
        esac
        exit 0
      SH
      FileUtils.chmod(0o755, binary)
      disk_binary = File.join(directory, "df")
      File.write(disk_binary, "#!/bin/sh\nprintf 'Filesystem 1024-blocks Used Available Capacity Mounted\\nfixture 20000000 1000000 19000000 5%% /\\n'\n")
      FileUtils.chmod(0o755, disk_binary)
      config = File.join(directory, "resolved.env")
      settings = { "APP_PRODUCT" => "inventory", "APP_HOST" => "localhost", "APP_PORT" => "3998", "ORGANIZATION_KEY" => "regression-project", "APP_DATABASE_USER" => "test_role", "PILOT_LOCALHOST_HTTP" => "1", "APP_IMAGE" => "smart-suite:operator-spec" }
      settings["POSTGRES_IMAGE"] = "smart-suite-postgres:operator-spec"
      settings["MIN_FREE_DISK_MB"] = "999999999" if mode == "disk_full"
      %w[DB_ADMIN_PASSWORD_FILE APP_DB_PASSWORD_FILE SECRET_KEY_BASE_FILE RAILS_MASTER_KEY_FILE SMTP_PASSWORD_FILE].each do |name|
        path = File.join(directory, name.downcase)
        File.write(path, "fictional fixture")
        settings[name] = path
      end
      File.write(config, settings.map { |key, value| "#{key}=#{value}" }.join("\n") + "\n")
      environment = File.join(directory, "instance.env")
      File.write(environment, "# Resolved by the isolated Docker stub\n")
      trace = File.join(directory, "calls.txt")
      destination = File.join(directory, "backup")
      script = File.expand_path("../../deploy/pilot/deploy.sh", __dir__)
      output, error, status = Open3.capture3({ "PATH" => "#{directory}:#{ENV.fetch('PATH')}", "DOCKER_HOST" => "unix:///isolated-test.sock", "XDG_RUNTIME_DIR" => directory, "PILOT_TEST_CONFIG" => config, "PILOT_TEST_MODE" => mode, "PILOT_TEST_TRACE" => trace }, "bash", script, environment, "--backup", destination)
      yield output + error, status, File.read(trace), destination
    end
  end

  it "rejects active one-off writers before stopping services or creating a backup" do
    exercise_backup("writer") do |output, status, calls, destination|
      expect(status).not_to be_success
      expect(output).to include("Stop active one-off console/task writers")
      expect(calls).not_to include("stop web worker")
      expect(File.exist?(destination)).to be(false)
    end
  end

  it "reports dump failures inside helpers and never resumes writers or marks completion" do
    exercise_backup("dump_failure") do |output, status, calls, destination|
      expect(status).not_to be_success
      expect(output).to include("Operation failed for regression-project-inventory", "No automatic rollback")
      expect(calls).to include("stop web worker", "pg_dump")
      expect(calls).to include("start --wait --wait-timeout 120 db")
      expect(calls.index("stop web worker")).to be < calls.index("start --wait --wait-timeout 120 db")
      expect(calls).not_to include("up -d --wait")
      expect(calls.index("SELECT 1")).to be < calls.index("pg_dump")
      expect(calls).not_to match(/ up .* (web|worker)(\n|$)/)
      expect(File.exist?(File.join(destination, "COMPLETE"))).to be(false)
    end
  end
  it "stops before dumping or resuming writers when database readiness fails" do
    exercise_backup("db_failure") do |output, status, calls, destination|
      expect(status).not_to be_success
      expect(output).to include("Operation failed for regression-project-inventory")
      expect(calls).to include("stop web worker", "start --wait --wait-timeout 120 db")
      expect(calls).not_to include("pg_dump")
      expect(File.exist?(File.join(destination, "COMPLETE"))).to be(false)
    end
  end
  it "rejects a missing PostgreSQL image before stopping writers" do
    exercise_backup("missing_postgres") do |output, status, calls, destination|
      expect(status).not_to be_success
      expect(output).to include("PostgreSQL image missing")
      expect(calls).not_to include("stop web worker", "pg_dump")
      expect(File.exist?(destination)).to be(false)
    end
  end
  it "rejects images without source provenance before stopping writers" do
    exercise_backup("no_revision") do |output, status, calls, destination|
      expect(status).not_to be_success
      expect(output).to include("Image lacks a full source revision label")
      expect(calls).not_to include("stop web worker", "pg_dump")
      expect(File.exist?(destination)).to be(false)
    end
  end

  it "refuses insufficient disk before creating backups or stopping writers" do
    exercise_backup("disk_full") do |output, status, calls, destination|
      expect(status).not_to be_success
      expect(output).to include("Insufficient disk space")
      expect(calls).not_to include("stop web worker", "pg_dump")
      expect(File.exist?(destination)).to be(false)
    end
  end
end
