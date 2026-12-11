
Rails.application.routes.draw do
  post "/login", to: "sessions#create"
  delete "/logout", to: "sessions#destroy"

  namespace :api do
    resource :wallet, only: [:show] do
      resources :transactions, only: [:index, :create]
    end
  end
end
