// Client side of the analytics pack (packs/analytics). PostHog is loaded only
// when the layout renders the posthog meta tags, i.e. when a project key is
// configured and the page is public (never in the admin).
// persistence: "memory" keeps PostHog from writing cookies or localStorage,
// so no consent banner is needed. Turbo navigations keep the same session.
let started = false

function start() {
  const key = document.querySelector('meta[name="posthog-key"]')?.content
  const host = document.querySelector('meta[name="posthog-host"]')?.content
  if (!key || started) return

  started = true
  import("posthog-js").then(({ default: posthog }) => {
    posthog.init(key, {
      api_host: host,
      persistence: "memory",
      person_profiles: "identified_only",
      capture_pageview: "history_change",
      capture_pageleave: true
    })
  })
}

document.addEventListener("turbo:load", start)
