Rails.application.routes.draw do
  get "up" => "rails/health#show"

  namespace :api do
    resource :status, only: :show, controller: "status"
  end
end
