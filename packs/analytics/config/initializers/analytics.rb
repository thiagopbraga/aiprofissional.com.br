# PostHog project key (public, starts with "phc_") and ingestion host.
# Leave the key empty to disable analytics (the default in development and test).
Rails.application.config.x.analytics.project_key =
  ENV["POSTHOG_PROJECT_KEY"].presence || Rails.application.credentials.dig(:posthog, :project_key)
Rails.application.config.x.analytics.host = ENV.fetch("POSTHOG_HOST", "https://us.i.posthog.com")

Rails.application.config.to_prepare do
  {
    "content.post_published" => "post_published",
    "newsletter.subscriber_confirmed" => "newsletter_subscribed",
    "newsletter.subscriber_unsubscribed" => "newsletter_unsubscribed",
    "search.performed" => "search_performed"
  }.each do |domain_event, analytics_event|
    Shared::Events.subscribe(domain_event, subscriber: :analytics) do |payload|
      next unless Analytics.enabled?

      Analytics::CaptureJob.perform_later(analytics_event, payload.merge(module: domain_event.split(".").first))
    end
  end
end
