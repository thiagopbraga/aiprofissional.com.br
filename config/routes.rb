# The bootstrap app only composes the routes that each pack owns
# (packs/*/config/routes/*.rb).
Rails.application.routes.draw do
  draw :identity
  draw :content
  draw :search
  draw :newsletter

  # Health check for Kamal and uptime monitors.
  get "up" => "rails/health#show", as: :rails_health_check
end
