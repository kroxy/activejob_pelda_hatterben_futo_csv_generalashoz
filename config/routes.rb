Rails.application.routes.draw do
  resources :exports, only: [:index, :create] do
    collection do
      get 'status/:filename', to: 'exports#status', as: 'status', constraints: { filename: /[^\/]+/ }
      get ':filename', to: 'exports#download', as: 'download', constraints: { filename: /[^\/]+/ }
    end
  end
  
  # File Exports (új export rendszer Job-ban adatbázis lekérdezéssel)
  get 'file_exports/index', to: 'file_exports#index', as: 'file_exports_index'
  get 'file_exports/list', to: 'file_exports#list', as: 'file_exports_list'
  post 'file_exports/export', to: 'file_exports#export', as: 'file_exports_export'
  get 'file_exports/download/:filename', to: 'file_exports#download', as: 'file_exports_download', constraints: { filename: /[^\/]+/ }
  
  resources :products
  
  root "exports#index"
end
