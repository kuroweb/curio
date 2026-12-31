Rails.application.routes.draw do
  get "up" => "rails/health#show"

  namespace :api do
    namespace :v1 do
      resource :status, only: :show, controller: "status"

      namespace :article do
        resources :articles, only: %i[index show] do
          resource :thumbnail, only: :show
          resource :translation, only: %i[show create]
          resource :detailed_digest, only: %i[show create]
        end
        resources :fields, only: :index
        resources :managed_fields, only: %i[index create update]
        resource :field_tab_setting, only: %i[show update], controller: "field_tab_setting"
        resource :tabs, only: %i[show update], controller: "tabs"
        resources :saved_articles, only: %i[index update destroy], param: :article_id
        get "editions/latest", to: "editions#latest"
        get "editions/:issued_on/candidates", to: "edition_candidates#index"
        resources :editions, only: %i[index show], param: :issued_on
        resources :edition_recompositions, only: %i[index create]
        resource :edition_field_setting, only: %i[show update], controller: "edition_field_setting"
      end

      namespace(:feedback) { resources :reactions, only: :create }

      namespace :source do
        resources :sources, only: %i[index show create update destroy] do
          post :fetch, on: :member
          get :deletion_preview, on: :member
        end
        resources :opml_imports, only: :create
        resources :trial_fetches, only: %i[show create]
        resources :excluded_sites, only: %i[index create destroy] do
          get :deletion_preview, on: :collection
        end
        resources :unreadable_sites, only: :index
      end
    end
  end
end
