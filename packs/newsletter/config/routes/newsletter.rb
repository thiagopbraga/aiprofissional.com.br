scope module: :newsletter, path: "newsletter" do
  post "/", to: "subscriptions#create", as: :newsletter_subscriptions
  get "confirmar/:token", to: "subscriptions#confirm", as: :confirm_newsletter_subscription
  get "sair/:token", to: "unsubscribes#show", as: :newsletter_unsubscribe
  post "sair/:token", to: "unsubscribes#create"
end

scope module: "newsletter/admin", path: "admin" do
  get "newsletter", to: "subscribers#index", as: :admin_newsletter_subscribers
end
