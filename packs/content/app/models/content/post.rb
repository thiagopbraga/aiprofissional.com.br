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
    before_save :save_tag_list, if: -> { @tag_names }
    after_commit :publish_events
    after_commit :go_live_later, on: %i[create update], if: -> { scheduled? && (saved_change_to_published_at? || saved_change_to_status?) }

    scope :live, -> { published.where(published_at: ..Time.current) }
    scope :recent, -> { order(published_at: :desc, id: :desc) }

    def reading_time_minutes
      [ (body.to_s.split.size / WORDS_PER_MINUTE.to_f).ceil, 1 ].max
    end

    def live?
      published? && published_at.present? && published_at <= Time.current
    end

    def scheduled?
      published? && published_at.present? && published_at.future?
    end

    def tag_list
      (@tag_names || tags.map(&:name)).join(", ")
    end

    # Kept in memory until the post is saved, so a failed save never
    # creates tags or taggings.
    def tag_list=(value)
      @tag_names = value.to_s.split(",").map(&:strip).compact_blank.uniq { |name| name.parameterize }
    end

    def reload(*)
      @tag_names = nil
      super
    end

    # Called by GoLiveJob when a scheduled post's date arrives. The date check
    # ignores jobs left behind by a post that was rescheduled or unpublished.
    def go_live(scheduled_for)
      return unless live? && published_at.to_i == scheduled_for.to_i

      Shared::Events.publish("content.post_published", post_id: id, slug: slug)
    end

    private
      def slug_source
        title
      end

      def set_published_at
        self.published_at = Time.current
      end

      def save_tag_list
        self.tags = @tag_names.map { |name| Tag.find_or_create_by_name!(name) }
        @tag_names = nil
      end

      # Events follow what readers can see: a scheduled post is announced
      # by GoLiveJob when its date arrives, not when it is saved.
      def publish_events
        event =
          if destroyed?
            "content.post_removed" if published?
          elsif live?
            live_before_last_save? ? "content.post_updated" : "content.post_published"
          elsif live_before_last_save?
            "content.post_removed"
          end

        Shared::Events.publish(event, post_id: id, slug: slug) if event
      end

      def live_before_last_save?
        return false if previously_new_record?

        published_before = published_at_before_last_save
        status_before_last_save == "published" && published_before.present? && published_before <= Time.current
      end

      def go_live_later
        GoLiveJob.set(wait_until: published_at).perform_later(id, published_at)
      end
  end
end
