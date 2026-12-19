Rails.application.routes.draw do
  resource :session, only: %i[ new show destroy ]
  # The PIN, after Google (decision 77): chosen the first time, typed on every sign-in and after 20 minutes without use.
  resource :pin, only: %i[ new create ]
  resource :unlock, only: %i[ new create ]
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
  # A publication is "Publicar" on an unpublished card's page, the ones that come from the connector.
  # A reorganization is the assistant's proposal to tidy up an organization's cards (MAR-7), the user's own: created by
  # asking for it, updated to apply the changes picked, destroyed to discard it. Its instruction is where the field
  # under it stands, and destroying it stops the assistant; its undo takes back the last one applied.
  resources :organizations, only: %i[ index show update ] do
    resources :searches, only: :create
    scope module: :organizations do
      resource :reorganization, only: %i[ show create update destroy ] do
        scope module: :reorganizations do
          resource :instruction, only: %i[ show destroy ]
          resource :undo, only: :create
        end
      end
    end
    resources :topics, only: %i[ create show edit update destroy ], shallow: true do
      resources :blocks, only: %i[ create update destroy ], shallow: true
      scope module: :topics do
        resources :versions, only: %i[ create update ]
        resource :undo, only: :create
        resource :redo, only: :create
        resource :instruction, only: %i[ show destroy ]
        resource :proposal, only: %i[ show create update destroy ]
        resource :publication, only: :create
        # The notice a reorganization left on a card it emptied or suggests deleting, put away with its ×.
        resource :deletion_suggestion, only: :destroy
        resources :animations, only: %i[ show create update destroy ]
        # The card's own video, removed to make a new one from nothing, and what a user says of it (decision 95).
        resource :card_video, only: :destroy
        resource :animation_feedback, only: :create
      end
    end
  end
  # What a phone shares to the app from another one (decision 134): Android posts it to create, as the manifest's
  # share_target says, and its page asks where it goes. Its recommendation is three cards more from the assistant; its
  # topics, every card, to pick one by hand; its card, the form it opens on with what was shared waiting in the field
  # (new asks which company a new card is for).
  resources :shares, only: %i[ create show ] do
    scope module: :shares do
      resource :recommendation, only: :create
      resources :topics, only: :index
      resource :card, only: %i[ new create ]
    end
  end
  # The notice of the cards' videos, at the foot of every page (decision 94): how they're going, and one closed.
  resources :animation_notices, only: %i[ index destroy ]
  # The user's settings, and for the developer and Mariano the switch of the assistant's proposals, for everyone
  # (decision 125).
  resource :settings, only: %i[ show update ] do
    scope module: :settings do
      resource :proposals, only: :update
    end
  end
  # The bell beside the avatar (decision 116): the list of what the others did, shown when it opens, and read once it
  # was shown.
  resource :news, only: %i[ show update ]
  # How the app is used, from the avatar menu.
  resource :faq, only: :show
  # Every company's cards as a CSV, from the avatar menu (decision 62).
  resource :export, only: :show
  # The welcome bubble on the home page, closed for good; opened again from the development panel (decision 101).
  resource :welcome, only: %i[ create destroy ]
  # An idea or a problem, from the footer of every page.
  resources :feedbacks, only: :create
  # The model's slider beside the assistant's button, to try things out on a cheaper model: never in production.
  resource :ai_model, only: :update if Rails.env.local?
  # The sky picked on the development panel (decision 101): never in production.
  resource :sky, only: :update if Rails.env.local?

  namespace :assistant do
    resources :messages, only: :create
    resources :feedbacks, only: :create
  end

  # The connector (decision 54). Claude finds out how to get in from the two .well-known documents, registers itself
  # as a client, asks the user on the consent page (an authorization: new is the page, create is Permitir and destroy
  # is Cancelar), trades the code it gets for a token, and then sends its JSON-RPC messages to the MCP endpoint with it.
  # The endpoint answers each POST at once, so there's no stream to GET and no session to DELETE.
  get ".well-known/oauth-protected-resource(/*resource)", to: "oauth/protected_resources#show", format: false, as: :oauth_protected_resource
  get ".well-known/oauth-authorization-server(/*issuer)", to: "oauth/authorization_servers#show", format: false, as: :oauth_authorization_server
  namespace :oauth do
    resources :clients, only: :create
    resource :authorization, only: %i[ new create destroy ]
    resource :token, only: :create
  end
  post "mcp", to: "mcp/messages#create", as: :mcp
  match "mcp", to: ->(env) { [ 405, { "allow" => "POST" }, [] ] }, via: %i[ get delete ]
  # Where Claude sends a file for a card, to a link request_file_upload gave it (decision 123).
  namespace :mcp do
    resources :uploads, only: :update
  end

  get "up" => "rails/health#show", as: :rails_health_check

  # What a phone's browser reads to install the app (decision 133). It asks for it without a session.
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest

  root "organizations#index"
end
