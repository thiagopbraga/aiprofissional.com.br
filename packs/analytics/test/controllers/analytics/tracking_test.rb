require "test_helper"

class Analytics::TrackingTest < ActionDispatch::IntegrationTest
  teardown { Analytics.config.project_key = nil }

  test "no tracking tags without a project key" do
    get root_path
    assert_select "meta[name=posthog-key]", count: 0
  end

  test "public pages carry the tracking tags, admin pages don't" do
    Analytics.config.project_key = "phc_test"

    get root_path
    assert_select "meta[name=posthog-key][content=phc_test]"

    sign_in_as identity_users(:admin)
    get admin_posts_path
    assert_select "meta[name=posthog-key]", count: 0
  end
end
