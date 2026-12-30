# PostHog project key (public, starts with "phc_") and ingestion host.
# Leave the key empty to disable analytics (the default in development and test).
# The credentials are shared by every environment, so their key only counts in
# production; elsewhere, set POSTHOG_PROJECT_KEY to turn analytics on.
Rails.application.config.x.analytics.project_key =
  ENV["POSTHOG_PROJECT_KEY"].presence ||
  (Rails.application.credentials.dig(:posthog, :project_key) if Rails.env.production?)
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
