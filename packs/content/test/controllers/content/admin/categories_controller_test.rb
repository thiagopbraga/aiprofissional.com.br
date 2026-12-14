require "test_helper"

class Content::Admin::CategoriesControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as identity_users(:admin) }

  test "creates a category" do
    post admin_categories_path, params: { category: { name: "Vídeos" } }

    assert_redirected_to admin_categories_path
    assert Content::Category.exists?(slug: "videos")
  end

  test "does not delete a category that has posts" do
    delete admin_category_path(content_categories(:artigos))

    assert_redirected_to admin_categories_path
    assert Content::Category.exists?(slug: "artigos")
  end
end
