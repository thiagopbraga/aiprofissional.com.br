require "test_helper"

class Content::PostsHelperTest < ActionView::TestCase
  include Content::PostsHelper

  test "render_markdown drops style and script blocks with their content" do
    html = render_markdown(<<~MARKDOWN)
      Antes

      <style>body { display: none }</style>

      <script>alert("oi")</script>

      <textarea>campo solto</textarea>

      Depois
    MARKDOWN

    assert_includes html, "<p>Antes</p>"
    assert_includes html, "<p>Depois</p>"
    assert_not_includes html, "display: none"
    assert_not_includes html, "alert"
    assert_not_includes html, "campo solto"
    assert_not_includes html, "<style"
    assert_not_includes html, "<script"
  end

  test "render_markdown keeps highlighted code and heading anchors" do
    html = render_markdown("## Título\n\n```ruby\nputs 1\n```\n")

    assert_includes html, %(<h2 id="titulo">Título</h2>)
    assert_includes html, %(data-language="ruby")
  end

  test "post_status_badge" do
    assert_dom_equal %(<span class="badge badge-published">Publicado</span>), post_status_badge(content_posts(:published))
    assert_dom_equal %(<span class="badge badge-draft">Rascunho</span>), post_status_badge(content_posts(:draft))
    assert_dom_equal %(<span class="badge badge-scheduled">Agendado</span>), post_status_badge(content_posts(:scheduled))
  end

  test "ai_summary_url opens each assistant with the summary prompt and the post link" do
    post = content_posts(:published)

    { claude: "https://claude.ai/new", chatgpt: "https://chatgpt.com/" }.each do |service, base|
      uri = URI.parse(ai_summary_url(service, post))
      prompt = Rack::Utils.parse_query(uri.query).fetch("q")

      assert_equal base, "#{uri.scheme}://#{uri.host}#{uri.path}"
      assert_equal ai_summary_prompt(post), prompt
      assert_includes prompt, post_url(post)
      assert_includes prompt, "faça um resumo em português"
      assert_not_includes uri.query, "+", "spaces must be encoded as %20"
    end
  end

  test "ai_summary_links opens both assistants in a new tab" do
    html = ai_summary_links(content_posts(:published))

    assert_equal 2, Nokogiri::HTML5.fragment(html).css("a[target=_blank][rel=noopener]").size
    assert_includes html, "Resumir com Claude"
    assert_includes html, "Resumir com ChatGPT"
  end
end
