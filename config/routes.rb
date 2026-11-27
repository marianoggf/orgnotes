Rails.application.routes.draw do
  resource :session, only: %i[ new destroy ]
  match "auth/:provider/callback", to: "sessions#create", via: %i[ get post ], as: :omniauth_callback
  get "auth/failure", to: "sessions#new"

  # A topic is created as a draft (from scratch, or as a copy of a saved one to edit it) and saved by update,
  # which also reorders it. Blocks are made, changed, moved and removed on a draft's form.
  # A search is what the user sends from the box over an organization's cards: Claude picks the cards it means.
  resources :organizations, only: %i[ index show update ] do
    resources :searches, only: :create
    resources :topics, only: %i[ create show edit update ], shallow: true do
      resources :blocks, only: %i[ create update destroy ], shallow: true
    end
  end
  resource :settings, only: %i[ show update ]
  # The model's slider beside the assistant's button, to try things out on a cheaper model: never in production.
  resource :ai_model, only: :update if Rails.env.local?

  namespace :assistant do
    resources :messages, only: %i[ create destroy ]
  end

  get "up" => "rails/health#show", as: :rails_health_check

  root "organizations#index"
end
