module Content
  # Announces a scheduled post when its publication date arrives, so search
  # (and any other subscriber) picks it up without a manual edit.
  class GoLiveJob < ApplicationJob
    queue_as :default

    def perform(post_id, scheduled_for)
      Post.find_by(id: post_id)&.go_live(scheduled_for)
    end
  end
end
