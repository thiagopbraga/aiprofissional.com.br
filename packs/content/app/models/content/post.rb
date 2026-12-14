module Content
  class Post < ApplicationRecord
    include Sluggable

    WORDS_PER_MINUTE = 200

    enum :status, { draft: "draft", published: "published" }, default: "draft", validate: true

    belongs_to :category, class_name: "Content::Category"
    has_many :taggings, class_name: "Content::Tagging", dependent: :destroy
    has_many :tags, through: :taggings

    validates :title, presence: true, length: { maximum: 200 }
    validates :body, presence: true
    validates :excerpt, length: { maximum: 300 }
    validates :source_url, format: { with: URI::RFC2396_PARSER.make_regexp(%w[http https]) }, allow_blank: true

    before_save :set_published_at, if: -> { published? && published_at.blank? }
    after_commit :publish_events

    scope :live, -> { published.where(published_at: ..Time.current) }
    scope :recent, -> { order(published_at: :desc, id: :desc) }

    def reading_time_minutes
      [ (body.to_s.split.size / WORDS_PER_MINUTE.to_f).ceil, 1 ].max
    end

    def tag_list
      tags.map(&:name).join(", ")
    end

    def tag_list=(value)
      names = value.to_s.split(",").map(&:strip).compact_blank.uniq { |name| name.parameterize }
      self.tags = names.map { |name| Tag.find_or_create_by_name!(name) }
    end

    private
      def slug_source
        title
      end

      def set_published_at
        self.published_at = Time.current
      end

      def publish_events
        event =
          if destroyed?
            "content.post_removed" if published?
          elsif published?
            saved_change_to_status? ? "content.post_published" : "content.post_updated"
          elsif saved_change_to_status? && status_before_last_save == "published"
            "content.post_removed"
          end

        Shared::Events.publish(event, post_id: id, slug: slug) if event
      end
  end
end
