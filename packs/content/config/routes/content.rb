scope module: :content do
  root "posts#index"

  resources :posts, only: %i[index show], path: "artigos"
  resources :categories, only: :show, path: "categorias"
  resources :tags, only: :show
  get "sobre", to: "pages#about", as: :about
  get "feed.xml", to: "feeds#show", defaults: { format: :rss }, as: :feed
  get "sitemap.xml", to: "sitemaps#show", defaults: { format: :xml }, as: :sitemap

  namespace :admin do
    root "posts#index"
    resources :posts
    resources :categories, except: :show
    resources :imports, only: %i[new create]
  end
end
