Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Translation routes
  root "translations#index"
  resources :translations, only: [:index] do
    collection do
      post :translate
    end
  end

  # Instruction pages
  get "instructions/go", to: "instructions#go"
  get "instructions/python", to: "instructions#python"
  get "instructions/swift", to: "instructions#swift"
  get "instructions/crystal", to: "instructions#crystal"

  # Translation logs
  get "translation_logs", to: "translation_logs#index"
  get "translation_logs/export", to: "translation_logs#export"
  delete "translation_logs/clear", to: "translation_logs#clear"
  get "translation_logs/node/:node_type", to: "translation_logs#show_node", as: :show_node_translation_log
end
