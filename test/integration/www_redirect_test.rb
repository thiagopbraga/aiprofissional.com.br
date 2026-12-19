require "test_helper"

class WwwRedirectTest < ActionDispatch::IntegrationTest
  test "www redirects to the apex domain keeping the path" do
    host! "www.aiprofissional.com.br"
    get "/artigos/abc?x=1"

    assert_response :moved_permanently
    assert_redirected_to "http://aiprofissional.com.br/artigos/abc?x=1"
  end

  test "health check answers" do
    get "/up"
    assert_response :success
  end
end
