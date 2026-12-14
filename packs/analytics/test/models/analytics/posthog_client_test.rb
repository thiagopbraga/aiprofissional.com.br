require "test_helper"

class Analytics::PosthogClientTest < ActiveSupport::TestCase
  FakeResponse = Struct.new(:code) do
    def is_a?(klass) = klass == Net::HTTPSuccess ? code == "200" : super
  end

  test "posts the event to the capture endpoint" do
    sent = nil
    http = ->(uri, body) { sent = [ uri, JSON.parse(body) ]; FakeResponse.new("200") }

    Analytics::PosthogClient.new(project_key: "phc_test", host: "https://us.i.posthog.com", http: http)
      .capture("post_published", post_id: 1)

    uri, body = sent
    assert_equal "https://us.i.posthog.com/i/v0/e/", uri.to_s
    assert_equal "phc_test", body["api_key"]
    assert_equal "post_published", body["event"]
    assert_equal 1, body["properties"]["post_id"]
    assert_equal false, body["properties"]["$process_person_profile"]
  end

  test "raises on a non-success answer so the job retries" do
    http = ->(_uri, _body) { FakeResponse.new("503") }

    assert_raises(Analytics::PosthogClient::Error) do
      Analytics::PosthogClient.new(project_key: "phc_test", host: "https://us.i.posthog.com", http: http).capture("x")
    end
  end
end
