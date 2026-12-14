module Content
  module PostsHelper
    ALLOWED_TAGS = (Rails::HTML5::SafeListSanitizer.allowed_tags.to_a +
      %w[table thead tbody tr th td pre code span sup del hr img figure figcaption]).freeze
    ALLOWED_ATTRIBUTES = (Rails::HTML5::SafeListSanitizer.allowed_attributes.to_a +
      %w[id class data-language src alt title href rel]).freeze

    # Markdown -> HTML, keeping headings with ids, tables, footnotes and
    # highlighted code while stripping scripts and event handlers.
    def render_markdown(markdown)
      sanitize Content::MarkdownRenderer.render(markdown), tags: ALLOWED_TAGS, attributes: ALLOWED_ATTRIBUTES
    end

    def published_date(post)
      return unless post.published_at

      tag.time l(post.published_at.to_date, format: :long), datetime: post.published_at.iso8601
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
