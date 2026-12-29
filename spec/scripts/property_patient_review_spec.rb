require "spec_helper"
require "open3"
require "tmpdir"
require "fileutils"
require "json"

RSpec.describe "Property/Patient local review launcher" do
  def launch_review(product, directory, environment = {})
    script = File.expand_path("../../bin/review_property_patient", __dir__)
    probe = <<~RUBY
      require "json"
      module Kernel
        def exec(*arguments)
          puts JSON.generate(environment: ENV.to_h.slice("APP_PRODUCT", "DATABASE_URL", "SUITE_WEBSITES_FILE", "SUITE_ROOT_DOMAIN"), arguments: arguments)
        end
      end
      load ARGV.shift
    RUBY
    Open3.capture3({ "RAILS_ENV" => "development", "SUITE_ROOT_DOMAIN" => nil }.merge(environment), RbConfig.ruby, "-e", probe, script, product, directory)
  end

  it "selects the existing review database, explicit website configuration and canonical port for each application" do
    Dir.mktmpdir do |directory|
      %w[property patient].each do |product|
        FileUtils.mkdir_p(["#{directory}/data", "#{directory}/attachments/#{product}", "#{directory}/website-assets"])
        database = "#{directory}/data/#{product}.sqlite3"
        File.write(database, "preserved fictional database")
        File.write("#{directory}/#{product}-websites.json", JSON.generate(sites: { "fictional.smart#{product}" => { kind: product == "property" ? "property" : "healthcare" } }))
        output, _error, status = launch_review(product, directory, "DATABASE_URL" => "sqlite3:wrong-old-database.sqlite3")
        expect(status).to be_success
        result = JSON.parse(output)
        expect(result.fetch("environment").fetch("DATABASE_URL")).to eq("sqlite3:#{database}")
        expect(result.fetch("environment").fetch("SUITE_WEBSITES_FILE")).to eq("#{directory}/#{product}-websites.json")
        expect(result.fetch("arguments")).to include(product == "property" ? "3381" : "3382")
        expect(File.read(database)).to eq("preserved fictional database")
      end
    end
  end

  it "refuses missing review data rather than silently creating an empty installation" do
    Dir.mktmpdir do |directory|
      _output, error, status = launch_review("property", directory)
      expect(status).not_to be_success
      expect(error).to include("Existing review database/configuration/storage required")
      expect(Dir.children(directory)).to be_empty
    end
  end

  it "cannot run Inventory or use production settings" do
    Dir.mktmpdir do |directory|
      expect(launch_review("inventory", directory).last).not_to be_success
      expect(launch_review("patient", directory, "RAILS_ENV" => "production").last).not_to be_success
    end
  end
end
