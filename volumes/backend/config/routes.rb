Rails.application.routes.draw do
  get "up" => "rails/health#show"

  namespace :api do
    namespace :v1 do
      resource :status, only: :show, controller: "status"

      namespace :source do
        resources :sources, only: %i[index show create update] do
          post :fetch, on: :member
        end
        resources :trial_fetches, only: %i[show create]
      end
    end
  end
end
