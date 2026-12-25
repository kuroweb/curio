Rails.application.routes.draw do
  # プロセスの死活確認用。DB は見ない。入口のプロキシからは届かない。
  get "up" => "rails/health#show"

  namespace :api do
    resource :status, only: :show, controller: "status"
  end
end
