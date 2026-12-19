require "test_helper"

class Search::ResultsControllerTest < ActionDispatch::IntegrationTest
  setup do
    Search::Entry.index(Content::Api.find_published_post(content_posts(:published).id))
  end

  test "shows matching posts" do
    get search_path(q: "prompt")

    assert_response :success
    assert_select "h2 a[href=?]", "/artigos/prompt-engineering-para-devs"
  end

  test "empty state" do
    get search_path(q: "kubernetes")

    assert_response :success
    assert_select ".empty"
  end

  test "form without query" do
    get search_path
    assert_response :success
  end
end
