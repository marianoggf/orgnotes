Rails.application.routes.draw do
  resource :session, only: %i[ new destroy ]
  match "auth/:provider/callback", to: "sessions#create", via: %i[ get post ], as: :omniauth_callback
  get "auth/failure", to: "sessions#new"

  get "up" => "rails/health#show", as: :rails_health_check

  root "organizations#index"
end
