module Content
  class Category < ApplicationRecord
    include Sluggable

    has_many :posts, class_name: "Content::Post", dependent: :restrict_with_error

    validates :name, presence: true, uniqueness: true

    scope :ordered, -> { order(:position, :name) }
  end
end
