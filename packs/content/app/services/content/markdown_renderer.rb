module Content
  # Turns the Markdown body of a post into HTML, with syntax highlighting for
  # fenced code blocks. The HTML is sanitized by Content::PostsHelper#render_markdown.
  class MarkdownRenderer
    EXTENSIONS = {
      fenced_code_blocks: true,
      tables: true,
      autolink: true,
      strikethrough: true,
      footnotes: true,
      no_intra_emphasis: true,
      space_after_headers: true
    }.freeze

    class HTML < Redcarpet::Render::HTML
      # Readable anchors: "## Título" -> <h2 id="titulo">
      def header(text, level)
        %(<h#{level} id="#{ActionController::Base.helpers.strip_tags(text).parameterize}">#{text}</h#{level}>)
      end

      def block_code(code, language)
        lexer = Rouge::Lexer.find_fancy(language.presence || "plaintext", code) || Rouge::Lexers::PlainText.new
        highlighted = Rouge::Formatters::HTML.new.format(lexer.lex(code))
        %(<pre class="highlight" data-language="#{ERB::Util.h(lexer.tag)}"><code>#{highlighted}</code></pre>)
      end
    end

    def self.render(markdown)
      renderer = HTML.new(safe_links_only: true)
      Redcarpet::Markdown.new(renderer, **EXTENSIONS).render(markdown.to_s)
    end
  end
end
