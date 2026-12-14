module Content
  class Tagging < ApplicationRecord
    belongs_to :post, class_name: "Content::Post"
    belongs_to :tag, class_name: "Content::Tag"
  end
end
