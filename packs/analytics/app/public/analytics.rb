# Analytics module. Public API: the "analytics/tracking" partial, rendered in
# the layout's <head>. Server-side it listens to domain events
# (content.post_published, newsletter.*, search.performed) and forwards them
# to PostHog in background jobs, so PostHog being down never affects a page.
module Analytics
  def self.config
    Rails.application.config.x.analytics
  end

  def self.enabled?
    config.project_key.present?
  end
end
