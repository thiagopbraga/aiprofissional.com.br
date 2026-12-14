scope module: :identity do
  resource :session, only: %i[new create destroy], path: "entrar"
end
