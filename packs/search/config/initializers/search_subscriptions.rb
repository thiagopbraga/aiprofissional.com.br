# Search reacts to content events; it never calls into Content's internals.
Rails.application.config.to_prepare do
  %w[content.post_published content.post_updated].each do |event|
    Shared::Events.subscribe(event, subscriber: :search) { |payload| Search::IndexPostJob.perform_later(payload[:post_id]) }
  end

  Shared::Events.subscribe("content.post_removed", subscriber: :search) do |payload|
    Search::RemovePostJob.perform_later(payload[:post_id])
  end
end
