require "test_helper"

class Newsletter::Admin::SubscribersControllerTest < ActionDispatch::IntegrationTest
  test "requires login" do
    get admin_newsletter_subscribers_path
    assert_redirected_to new_session_path
  end

  test "lists subscribers and exports confirmed ones as CSV" do
    sign_in_as identity_users(:admin)

    get admin_newsletter_subscribers_path
    assert_response :success
    assert_select "td", text: "pendente@example.com"

    get admin_newsletter_subscribers_path(format: :csv)
    assert_response :success
    assert_includes response.body, "leitor@example.com"
    assert_not_includes response.body, "pendente@example.com"
  end
end
