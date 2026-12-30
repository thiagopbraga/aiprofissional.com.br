module Content
  module PostsHelper
    ALLOWED_TAGS = (Rails::HTML5::SafeListSanitizer.allowed_tags.to_a +
      %w[table thead tbody tr th td pre code span sup del hr img figure figcaption]).freeze
    ALLOWED_ATTRIBUTES = (Rails::HTML5::SafeListSanitizer.allowed_attributes.to_a +
      %w[id class data-language src alt title href rel]).freeze

    # Removed together with what is inside them. The sanitizer alone drops
    # the tags but keeps their content, so CSS or JavaScript would show up
    # as text in the post.
    REMOVED_WITH_CONTENT = %w[script style iframe noscript template textarea title noembed object].freeze

    # Each link opens the assistant with the summary request already typed
    # in the prompt box (the q parameter), so the reader only presses Enter.
    AI_SUMMARY_SERVICES = {
      claude: { name: "Claude", url: "https://claude.ai/new" },
      chatgpt: { name: "ChatGPT", url: "https://chatgpt.com/" }
    }.freeze

    # Markdown -> HTML, keeping headings with ids, tables, footnotes and
    # highlighted code while stripping scripts and event handlers.
    def render_markdown(markdown)
      fragment = Nokogiri::HTML5.fragment(Content::MarkdownRenderer.render(markdown))
      fragment.css(*REMOVED_WITH_CONTENT).each(&:remove)

      sanitize fragment.to_html, tags: ALLOWED_TAGS, attributes: ALLOWED_ATTRIBUTES
    end

    # "Agendado" while a published post waits for its date, so the admin
    # can tell it apart from a post that is already on the blog.
    def post_status_badge(post)
      state =
        if post.scheduled?
          "scheduled"
        elsif post.published?
          "published"
        else
          "draft"
        end

      tag.span t(state, scope: "content.post.states"), class: "badge badge-#{state}"
    end

    def published_date(post)
      return unless post.published_at

      tag.time l(post.published_at.to_date, format: :long), datetime: post.published_at.iso8601
    end

    def ai_summary_prompt(post)
      <<~PROMPT.strip
        Leia este artigo do blog AI Profissional e faça um resumo em português: #{post_url(post)}

        Quero: a ideia principal em 2 frases, os 3 a 5 pontos mais importantes em tópicos, e o que um desenvolvedor pode aplicar na prática. Cite os dados e estudos que o artigo usa.
      PROMPT
    end

    # Percent-encoding (spaces as %20, not +) so every assistant reads the
    # prompt back exactly as written.
    def ai_summary_url(service, post)
      "#{AI_SUMMARY_SERVICES.fetch(service)[:url]}?q=#{ERB::Util.url_encode(ai_summary_prompt(post))}"
    end

    def ai_summary_links(post)
      links = AI_SUMMARY_SERVICES.map do |service, config|
        link_to "Resumir com #{config[:name]}", ai_summary_url(service, post),
          class: "ai-summary-link", target: "_blank", rel: "noopener", data: { ai_summary: service }
      end

      tag.nav safe_join(links), class: "ai-summary", aria: { label: "Resumir este artigo com IA" }
    end

    def post_json_ld(post)
      {
        "@context": "https://schema.org",
        "@type": "BlogPosting",
        headline: post.title,
        description: post.excerpt,
        datePublished: post.published_at&.iso8601,
        dateModified: post.updated_at.iso8601,
        url: post_url(post),
        inLanguage: "pt-BR",
        keywords: post.tags.map(&:name).join(", ")
      }.compact
    end
  end
end
