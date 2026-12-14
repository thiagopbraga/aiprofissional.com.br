module Content
  class Tag < ApplicationRecord
    include Sluggable

    has_many :taggings, class_name: "Content::Tagging", dependent: :destroy
    has_many :posts, through: :taggings

    validates :name, presence: true

    def self.find_or_create_by_name!(name)
      find_by(slug: name.parameterize) || create!(name: name)
    end
  end
end
