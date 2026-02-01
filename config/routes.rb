Rails.application.routes.draw do
  resources :exports, only: [:index, :create] do
    collection do
      get 'status/:filename', to: 'exports#status', as: 'status', constraints: { filename: /[^\/]+/ }
      get ':filename', to: 'exports#download', as: 'download', constraints: { filename: /[^\/]+/ }
    end
  end
  
  resources :products
  
  root "exports#index"
end
