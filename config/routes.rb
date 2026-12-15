# The bootstrap app only composes the routes that each pack owns
# (packs/*/config/routes/*.rb).
Rails.application.routes.draw do
  # www.aiprofissional.com.br -> aiprofissional.com.br (one canonical host for SEO).
  constraints(host: /\Awww\.aiprofissional\.com\.br\z/) do
    match "(*path)", via: :all, to: redirect(status: 301) { |_params, request|
      "#{request.protocol}#{request.host.delete_prefix("www.")}#{request.fullpath}"
    }
  end

  draw :identity
  draw :content
  draw :search
  draw :newsletter

  # Health check for Kamal and uptime monitors.
  get "up" => "rails/health#show", as: :rails_health_check
end
