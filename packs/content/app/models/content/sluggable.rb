module Content
  module Sluggable
    extend ActiveSupport::Concern

    SLUG_FORMAT = /\A[a-z0-9]+(?:-[a-z0-9]+)*\z/

    included do
      before_validation :assign_slug, if: -> { slug.blank? }
      validates :slug, presence: true, uniqueness: true, format: { with: SLUG_FORMAT }
    end

    def to_param
      slug_was.presence || slug
    end

    private
      def slug_source
        name
      end

      def assign_slug
        base = slug_source.to_s.parameterize
        return if base.blank?

        candidate, suffix = base, 1
        candidate = "#{base}-#{suffix += 1}" while self.class.where.not(id: id).exists?(slug: candidate)
        self.slug = candidate
      end
  end
end
