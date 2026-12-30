Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    get "me", to: "me#show"
    post "telegram/login", to: "registrations#create", as: :telegram_login
    resources :families, only: %i[ index create ]
    post "families/join", to: "families#join", as: :join_family
    get "families/:family_id/menu", to: "menus#show", as: :family_menu, constraints: { family_id: /\d+/ }
    scope "families/:family_id/menu/manage", as: :family_menu_management, controller: :menu_management,
      constraints: { family_id: /\d+/, id: /\d+/, dish_id: /\d+/, group_id: /\d+/ } do
      get "", action: :show
      post "categories", action: :create_category
      patch "categories/:id", action: :update_category
      post "dishes", action: :create_dish
      patch "dishes/:id", action: :update_dish
      post "dishes/:dish_id/portions", action: :create_portion
      patch "dishes/:dish_id/portions/:id", action: :update_portion
      post "modifier_groups", action: :create_group
      patch "modifier_groups/:id", action: :update_group
      post "modifier_groups/:group_id/options", action: :create_option
      patch "modifier_groups/:group_id/options/:id", action: :update_option
    end
    get "families/:family_id/orders", to: "orders#index", as: :family_orders, constraints: { family_id: /\d+/ }
    post "families/:family_id/orders", to: "orders#create", constraints: { family_id: /\d+/ }
    patch "families/:family_id/orders/:order_id/status", to: "orders#update_status", as: :family_order_status,
      constraints: { family_id: /\d+/, order_id: /\d+/ }
  end

  # Defines the root path route ("/")
  # root "posts#index"
end
