module Search
  class RemovePostJob < ApplicationJob
    queue_as :default

    def perform(post_id)
      Entry.remove(post_id)
    end
  end
end
