Rails.application.routes.draw do
  resource :session, only: %i[ new destroy ]
  match "auth/:provider/callback", to: "sessions#create", via: %i[ get post ], as: :omniauth_callback
  get "auth/failure", to: "sessions#new"

  # A topic is created as a draft (from scratch, or as a copy of a saved one to edit it) and saved by update,
  # which also reorders it. Blocks are made, changed, moved and removed on a draft's form. While it's edited, a
  # draft saves itself into its card as a new version, and an undo or a redo moves the card between its versions.
  # Updating a version, from the card's history, takes the card back to it on a draft and opens the form.
  # The instruction is where the assistant's field under a draft's card stands, for a form that missed its stream;
  # destroying it stops the assistant while it works.
  # A saved card's proposal is the assistant's improvements, beside it: created by asking for it, updated to accept
  # it into the card, destroyed to discard it.
  # A search is what the user sends from the box over an organization's cards: Claude picks the cards it means.
  resources :organizations, only: %i[ index show update ] do
    resources :searches, only: :create
    resources :topics, only: %i[ create show edit update destroy ], shallow: true do
      resources :blocks, only: %i[ create update destroy ], shallow: true
      scope module: :topics do
        resources :versions, only: %i[ create update ]
        resource :undo, only: :create
        resource :redo, only: :create
        resource :instruction, only: %i[ show destroy ]
        resource :proposal, only: %i[ show create update destroy ]
      end
    end
  end
  resource :settings, only: %i[ show update ]
  # How the app is used, from the avatar menu.
  resource :faq, only: :show
  # The welcome bubble on the home page, closed for good.
  resource :welcome, only: :destroy
  # An idea or a problem, from the footer of every page.
  resources :feedbacks, only: :create
  # The model's slider beside the assistant's button, to try things out on a cheaper model: never in production.
  resource :ai_model, only: :update if Rails.env.local?

  namespace :assistant do
    resources :messages, only: :create
    resources :feedbacks, only: :create
  end

  get "up" => "rails/health#show", as: :rails_health_check

  root "organizations#index"
end
