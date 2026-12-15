require "test_helper"

class Identity::SessionsControllerTest < ActionDispatch::IntegrationTest
  setup { @user = identity_users(:admin) }

  test "new" do
    get new_session_path
    assert_response :success
  end

  test "create with valid credentials" do
    post session_path, params: { email_address: @user.email_address, password: "password" }

    assert_redirected_to admin_root_path
    assert cookies[:session_id]
  end

  test "create returns to the page that asked for login" do
    get admin_categories_path
    post session_path, params: { email_address: @user.email_address, password: "password" }

    assert_redirected_to admin_categories_url
  end

  test "create with invalid credentials" do
    post session_path, params: { email_address: @user.email_address, password: "wrong" }

    assert_redirected_to new_session_path
    assert_nil cookies[:session_id]
  end

  test "destroy" do
    sign_in_as(@user)

    delete session_path

    assert_redirected_to root_path
    assert_empty cookies[:session_id]
  end
end
