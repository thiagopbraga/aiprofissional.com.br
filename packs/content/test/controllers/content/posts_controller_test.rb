require "test_helper"

class Content::PostsControllerTest < ActionDispatch::IntegrationTest
  test "home lists only live posts" do
    get root_path

    assert_response :success
    assert_select "h2", text: "Prompt engineering para devs"
    assert_select "h2", text: "Rascunho sobre agentes", count: 0
    assert_select "h2", text: "Post agendado", count: 0
  end

  test "shows a published post with SEO tags" do
    get post_path(content_posts(:published))

    assert_response :success
    assert_select "h1", "Prompt engineering para devs"
    assert_select "meta[name=description][content=?]", "Um resumo prático."
    assert_select "meta[property='og:type'][content=article]"
    assert_select "meta[property='og:image'][content=?]", "http://www.example.com/og-image.png"
    assert_select "meta[name='twitter:card'][content=summary_large_image]"
    assert_select "script[type='application/ld+json']"
  end

  test "a published post shows reading time and AI summary links" do
    post = content_posts(:published)
    get post_path(post)

    assert_select ".post header .post-meta", text: /\d+ min de leitura/
    assert_select ".ai-summary a[target=_blank][rel=noopener]", 2
    assert_select ".ai-summary a[href^='https://claude.ai/new?q=']", text: "Resumir com Claude"
    assert_select ".ai-summary a[href^='https://chatgpt.com/?q=']", text: "Resumir com ChatGPT"
    assert_select ".ai-summary a[href*=?]", ERB::Util.url_encode(post_url(post)), 2
  end

  test "drafts are not found" do
    get post_path(content_posts(:draft))
    assert_response :not_found
  end

  test "category and tag pages" do
    get category_path(content_categories(:artigos))
    assert_response :success

    content_posts(:published).update!(tag_list: "LLM")
    get tag_path("llm")
    assert_response :success
    assert_select "h2", text: "Prompt engineering para devs"
  end

  test "about page" do
    get about_path
    assert_response :success
  end

  test "rss feed" do
    get feed_path

    assert_response :success
    assert_equal "application/rss+xml", response.media_type
    assert_includes response.body, "prompt-engineering-para-devs"
    assert_not_includes response.body, "rascunho-sobre-agentes"
  end

  test "sitemap" do
    get sitemap_path

    assert_response :success
    assert_includes response.body, "/artigos/prompt-engineering-para-devs"
    assert_includes response.body, "/categorias/artigos"
    assert_not_includes response.body, "rascunho-sobre-agentes"
  end
end
