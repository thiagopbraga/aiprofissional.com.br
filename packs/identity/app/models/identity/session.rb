module Identity
  class Session < ApplicationRecord
    belongs_to :user, class_name: "Identity::User"
  end
end
