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
end
