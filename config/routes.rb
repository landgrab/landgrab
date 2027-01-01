# frozen_string_literal: true

Rails.application.routes.draw do
  # Where pages link to for an uploaded file (see config.active_storage.resolve_model_to_route): straight to
  # the storage provider when possible, and otherwise to the app URL which redirects there.
  # Rails drops the host when a path is asked for, so use polymorphic_url (not url_for, polymorphic_path
  # or link_to with the file itself). image_tag is fine.
  direct :direct_file do |file, options|
    DirectFileUrlService.url_for(file) || route_for(:rails_storage_redirect, file, options)
  end

  devise_for :users,
             controllers: {
               registrations: 'registrations',
               passwords: 'passwords',
               omniauth_callbacks: 'users/omniauth_callbacks'
             }
  as :user do
    get '/settings/profile' => 'registrations#edit', as: 'edit_profile'
    get '/settings/password' => 'registrations#edit_password', as: 'custom_edit_password'
    get '/refer/:referral_token', to: 'registrations#referral', as: :referral
  end

  get '/settings/notifications', to: 'notification_settings#edit', as: :edit_notification_settings
  patch '/settings/notifications', to: 'notification_settings#update', as: :notification_settings

  get '/unsubscribe/bulletins/:token', to: 'bulletin_unsubscribes#show', as: :bulletin_unsubscribe
  post '/unsubscribe/bulletins/:token', to: 'bulletin_unsubscribes#create'
  post '/unsubscribe/bulletins/:token/one_click', to: 'bulletin_one_click_unsubscribes#create', as: :bulletin_one_click_unsubscribe

  root to: 'static_pages#homepage'

  get '/users/me', to: 'users#me', as: :my_profile
  get '/users/:username', to: 'users#profile', as: :user_profile

  resources :comments, only: %i[create update destroy]

  resources :teams, only: %i[show] do
    get :embed, on: :member
    get :posts, on: :member
  end

  resources :tiles, only: %i[index show] do
    get :embed, on: :member
    get :posts, on: :member
  end

  resources :plots, only: %i[show] do
    get :embed, on: :member
    get :map_tiles, on: :member
    get :posts, on: :member
  end

  resources :posts, only: %i[show] do
    get 'access/:access_key', action: :access, on: :member, as: :access
  end

  resources :projects, only: %i[index show] do
    get :explore, on: :member
    get :find_tile, on: :member
    get :posts, on: :member
    get :welcome, on: :member
  end

  resources :redemption_invites, path: 'invites', only: %i[create update] do
    get 'redeem/:token', on: :member, action: :redeem, as: :redeem
  end

  resources :subscriptions, only: %i[index show] do
    delete :cancel, on: :member
    post :resume, on: :member
    post :redeem, on: :member, action: :redeem_own, as: :redeem_own

    post :manage_billing, on: :collection

    post 'choose_tile/:tile_hashid', on: :member, action: :choose_tile, as: :choose_tile
  end

  get '/checkout/checkout'
  get '/checkout/generate'
  get '/checkout/success'

  get '/about', to: 'static_pages#about'
  get '/explore', to: 'static_pages#explore'
  get '/my_tile', to: 'static_pages#my_tile'
  get '/support', to: 'static_pages#support'

  namespace :admin do
    root to: 'dashboard#dashboard', as: :dashboard

    get '/settings' => 'dashboard#settings', as: :settings

    resources :comments, only: %i[index show]
    resources :teams, only: %i[create index show new edit update]
    resources :tiles, only: %i[create index show new]
    resources :plots, only: %i[create index show new edit update] do
      get :flight_area, on: :member
      get :tile_video_route, on: :member
    end
    resources :posts, only: %i[create index show new edit update] do
      get :bulk_association_edit, on: :member
      post :bulk_association_update, on: :member
    end
    resources :bulletins, only: %i[create index show new edit update destroy] do
      get :preview, on: :member
      post :send_test, on: :member
      post :confirm, on: :member
    end
    resources :media_images, only: %i[create update]
    resources :post_views, only: %i[index]
    resources :email_deliveries, only: %i[index]
    resources :prices, only: %i[create index show new edit update]
    resources :projects, only: %i[create index show new edit update]
    resources :promo_codes, only: %i[create index show new edit update]
    resources :redemption_invites, only: %i[create index edit update]
    resources :subscriptions, only: %i[index show edit update] do
      post :refresh, on: :member
    end
    resources :users, only: %i[index show edit update]
    resources :video_thumbnails, only: %i[create]
  end

  namespace :webhook do
    post '/stripe' => 'stripe#webhook'
  end
end
