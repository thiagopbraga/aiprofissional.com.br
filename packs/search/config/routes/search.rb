scope module: :search do
  get "busca", to: "results#index", as: :search
end
