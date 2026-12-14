require "test_helper"

class Identity::UserTest < ActiveSupport::TestCase
  test "downcases and strips email_address" do
    user = Identity::User.new(email_address: " ADMIN@EXAMPLE.COM ")
    assert_equal "admin@example.com", user.email_address
  end
end
