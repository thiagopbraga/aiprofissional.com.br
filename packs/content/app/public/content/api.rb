module Content
  # The only entry point other packs may use to read content.
  # Returns immutable value objects, never ActiveRecord models.
  module Api
    # body is Markdown; body_text is the same content as plain text (for search, e-mail previews...).
    PostSummary = Data.define(:id, :title, :slug, :excerpt, :body, :body_text, :published_at, :category_name, :tag_names, :path)

    class << self
      def published_posts(limit: nil)
        scope = Post.live.recent.includes(:category, :tags)
        scope = scope.limit(limit) if limit
        scope.map { |post| summarize(post) }
      end

      # Returns nil when the post does not exist or is not public.
      def find_published_post(id)
        post = Post.live.includes(:category, :tags).find_by(id: id)
        summarize(post) if post
      end

      private
        def plain_text(markdown)
          html = MarkdownRenderer.render(markdown)
          Rails::HTML5::FullSanitizer.new.sanitize(html).squish
        end

        def summarize(post)
          PostSummary.new(
            id: post.id,
            title: post.title,
            slug: post.slug,
            excerpt: post.excerpt,
            body: post.body,
            body_text: plain_text(post.body),
            published_at: post.published_at,
            category_name: post.category.name,
            tag_names: post.tags.map(&:name),
            path: Rails.application.routes.url_helpers.post_path(post)
          )
        end
    end
  end
end
