require "test_helper"

class Content::ApiTest < ActiveSupport::TestCase
  test "published_posts returns value objects for live posts only" do
    posts = Content::Api.published_posts

    assert_equal [ "prompt-engineering-para-devs" ], posts.map(&:slug)
    assert_kind_of Content::Api::PostSummary, posts.first
    assert_equal "Artigos", posts.first.category_name
    assert_equal "/artigos/prompt-engineering-para-devs", posts.first.path
  end

  test "find_published_post hides drafts" do
    assert_not_nil Content::Api.find_published_post(content_posts(:published).id)
    assert_nil Content::Api.find_published_post(content_posts(:draft).id)
  end

  test "body_text is the Markdown body as plain text" do
    post = Content::Api.find_published_post(content_posts(:published).id)

    assert_equal "Introdução Texto do post com código.", post.body_text
  end
end
