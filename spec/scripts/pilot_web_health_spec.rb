require "spec_helper"
require "net/http"

RSpec.describe "Pilot web health probe" do
  let(:script) { File.expand_path("../../deploy/pilot/web_health.rb", __dir__) }
  let(:http) { instance_double(Net::HTTP) }

  before do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with("APP_HOST").and_return("practice.example.test")
    allow(Net::HTTP).to receive(:new).with("127.0.0.1", 3000, nil).and_return(http)
    allow(http).to receive(:open_timeout=).with(2)
    allow(http).to receive(:read_timeout=).with(2)
    allow(http).to receive(:max_retries=).with(0)
    allow(http).to receive(:start).and_yield(http)
  end

  it "accepts a healthy response with the configured host and no environment proxy" do
    expect(http).to receive(:request) do |request|
      expect(request.path).to eq("/up")
      expect(request["Host"]).to eq("practice.example.test")
      Net::HTTPOK.new("1.1", "200", "OK")
    end
    expect { load script }.not_to raise_error
  end

  { Net::HTTPFound => "302", Net::HTTPServiceUnavailable => "503" }.each do |response_class, code|
    it "rejects HTTP #{code} rather than declaring the service healthy" do
      allow(http).to receive(:request).and_return(response_class.new("1.1", code, "Fixture"))
      expect do
        expect { load script }.to raise_error(SystemExit) { |error| expect(error.status).to eq(1) }
      end.to output("Web health check returned HTTP #{code}\n").to_stderr
    end
  end

  it "does not mask a network timeout" do
    allow(http).to receive(:start).and_raise(Net::ReadTimeout)
    expect { load script }.to raise_error(Net::ReadTimeout)
  end

  it "rejects a missing configured host before making a request" do
    allow(ENV).to receive(:fetch).with("APP_HOST").and_raise(KeyError)
    expect(http).not_to receive(:start)
    expect { load script }.to raise_error(KeyError)
  end
end
