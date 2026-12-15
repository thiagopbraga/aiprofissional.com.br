require "test_helper"

class BrowserSupportTest < ActionDispatch::IntegrationTest
  test "old browsers can read the blog" do
    get root_path, headers: { "User-Agent" => "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_13_6) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/13.1.2 Safari/605.1.15" }
    assert_response :success
  end
end
