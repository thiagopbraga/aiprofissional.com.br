scope module: :newsletter, path: "newsletter" do
  post "/", to: "subscriptions#create", as: :newsletter_subscriptions
  # GET only shows a button: e-mail scanners follow links, but don't submit forms.
  get "confirmar/:token", to: "confirmations#show", as: :confirm_newsletter_subscription
  post "confirmar/:token", to: "confirmations#create"
  get "sair/:token", to: "unsubscribes#show", as: :newsletter_unsubscribe
  post "sair/:token", to: "unsubscribes#create"
end

scope module: "newsletter/admin", path: "admin" do
  get "newsletter", to: "subscribers#index", as: :admin_newsletter_subscribers
end
