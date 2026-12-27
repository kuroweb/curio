Rails.application.routes.draw do
  get "up" => "rails/health#show"

  namespace :api do
    namespace :v1 do
      resource :status, only: :show, controller: "status"

      namespace :article do
        resources :articles, only: :index do
          resource :thumbnail, only: :show
        end
        resources :saved_articles, only: %i[index update destroy], param: :article_id
        get "editions/latest", to: "editions#latest"
        get "editions/:issued_on/topics/:topic_id/deep_dive", to: "deep_dives#show"
        resources :editions, only: %i[index show], param: :issued_on
      end

      namespace :feedback do
        resources :reactions, only: :create
      end

      namespace :source do
        resources :sources, only: %i[index show create update destroy] do
          post :fetch, on: :member
          get :deletion_preview, on: :member
        end
        resources :trial_fetches, only: %i[show create]
      end
    end
  end
end
