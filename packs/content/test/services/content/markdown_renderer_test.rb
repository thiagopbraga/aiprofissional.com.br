require "test_helper"

class Content::MarkdownRendererTest < ActiveSupport::TestCase
  test "renders headings with anchors and highlights code" do
    html = Content::MarkdownRenderer.render("## Título\n\n```ruby\nputs 1\n```\n")

    assert_includes html, %(<h2 id="titulo">Título</h2>)
    assert_includes html, %(class="highlight")
    assert_includes html, %(data-language="ruby")
  end
end
