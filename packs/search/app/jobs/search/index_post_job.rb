module Search
  class IndexPostJob < ApplicationJob
    queue_as :default
    retry_on StandardError, wait: :polynomially_longer, attempts: 5

    def perform(post_id)
      post = Content::Api.find_published_post(post_id)
      post ? Entry.index(post) : Entry.remove(post_id)
    end
  end
end
