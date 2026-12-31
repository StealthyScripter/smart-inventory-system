# Fixed container-local probe. Never use an operator HTTP_PROXY for health.
require "net/http"

http = Net::HTTP.new("127.0.0.1", 3000, nil)
http.open_timeout = 2
http.read_timeout = 2
http.max_retries = 0
request = Net::HTTP::Get.new("/up", "Host" => ENV.fetch("APP_HOST"))
response = http.start { |client| client.request(request) }
abort "Web health check returned HTTP #{response.code}" unless response.is_a?(Net::HTTPSuccess)
