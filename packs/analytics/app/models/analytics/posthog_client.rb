require "net/http"

module Analytics
  # Thin adapter over PostHog's capture endpoint. Swapping analytics vendors
  # means replacing this class only (Replaceability).
  class PosthogClient
    TIMEOUT = 5

    def initialize(project_key: Analytics.config.project_key, host: Analytics.config.host, http: nil)
      @project_key, @host, @http = project_key, host, http
    end

    def capture(event, properties = {})
      uri = URI.join(@host, "/i/v0/e/")
      body = {
        api_key: @project_key,
        event: event,
        distinct_id: "server",
        properties: properties.merge("$process_person_profile": false, source: "server"),
        timestamp: Time.current.iso8601
      }.to_json

      response = (@http || method(:post)).call(uri, body)
      raise Error, "PostHog answered #{response.code}" unless response.is_a?(Net::HTTPSuccess)

      response
    end

    class Error < StandardError; end

    private
      def post(uri, body)
        Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout: TIMEOUT, read_timeout: TIMEOUT) do |http|
          http.post(uri.path, body, "Content-Type" => "application/json")
        end
      end
  end
end
