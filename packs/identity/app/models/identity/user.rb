module Identity
  class User < ApplicationRecord
    has_secure_password
    has_many :sessions, class_name: "Identity::Session", dependent: :destroy

    normalizes :email_address, with: ->(email) { email.strip.downcase }

    validates :email_address, presence: true, uniqueness: true
  end
end
