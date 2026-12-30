Rails.application.routes.draw do
  get "/", to: "suite_websites#show", constraints: ->(request) { request.env["smart_suite.website"].present? }
  get "suite-public/*filename", to: "suite_websites#photograph", format: false
  get "company", to: "suite#company"
  get "apps/patient", to: "patient_portal/landing#index"
  get "apps/property", to: "property_portal/landing#index"
  get "apps/:product", to: "suite#landing", as: :product_landing, constraints: { product: /inventory|property|patient/ }
  resource :workspace, only: [:show, :update]
  resource :business, only: [:edit, :update]

  %w[inventory].each do |product|
    get "#{product}/sign_in", to: "sessions#new", defaults: { login_context: product }
    post "#{product}/sign_in", to: "sessions#create", defaults: { login_context: product }
    get "#{product}/sign_up", to: "merchant_registrations#new", defaults: { login_context: product }
    post "#{product}/sign_up", to: "merchant_registrations#create", defaults: { login_context: product }
  end
  get "patient/sign_in", to: "patient_portal/sessions#new"
  post "patient/sign_in", to: "patient_portal/sessions#create"
  delete "patient/sign_out", to: "patient_portal/sessions#destroy"
  get "patient/sign_up", to: "patient_portal/registrations#new"
  post "patient/sign_up", to: "patient_portal/registrations#create"
  get "patient/portal/sign_in", to: "patient_portal/sessions#new"
  post "patient/portal/sign_in", to: "patient_portal/sessions#create"
  delete "patient/portal/sign_out", to: "patient_portal/sessions#destroy"
  get "patient/activate", to: "patient_portal/activations#show"
  post "patient/activate", to: "patient_portal/activations#create"
  get "patient/password/new", to: "patient_portal/passwords#new"
  post "patient/password", to: "patient_portal/passwords#create"
  get "patient/password/edit", to: "patient_portal/passwords#edit"
  patch "patient/password", to: "patient_portal/passwords#update"
  get "property/sign_in", to: "property_portal/sessions#new"
  post "property/sign_in", to: "property_portal/sessions#create"
  delete "property/sign_out", to: "property_portal/sessions#destroy"
  get "property/tenant/sign_in", to: "property_portal/sessions#new"
  post "property/tenant/sign_in", to: "property_portal/sessions#create"
  delete "property/tenant/sign_out", to: "property_portal/sessions#destroy"
  get "property/sign_up", to: "property_portal/registrations#new"
  post "property/sign_up", to: "property_portal/registrations#create"
  get "property/activate", to: "property_portal/activations#show"
  post "property/activate", to: "property_portal/activations#create"
  get "property/password/new", to: "property_portal/passwords#new"
  post "property/password", to: "property_portal/passwords#create"
  get "property/password/edit", to: "property_portal/passwords#edit"
  patch "property/password", to: "property_portal/passwords#update"
  namespace :property_portal, path: "property", as: :property do
    root "overview#index"
    get "help", to: "help#show", as: :help
    get "projects", to: "manager_workspace#index", as: :projects
    get "projects/:property_id/units/:unit_id(/:section)", to: "manager_workspace#unit", as: :rental_unit
    resources :units, controller: "units", only: [:new, :create, :edit, :update]
    get "projects/:property_id/unit(/:section)", to: "manager_workspace#unit", as: :unit_workspace
    get "projects/:property_id(/:section)", to: "manager_workspace#show", as: :project
    get "profile", to: "manager_workspace#profile", as: :profile
    get "tenant", to: "tenancy#show", as: :tenant_home
    patch "tenant", to: "tenancy#update", as: nil
    resource :workspace, only: [:show, :update], controller: "workspaces"
    resources :leases, except: [:destroy]
    resources :maintenance_requests, except: [:destroy]
    resources :conditions, only: [:index, :show, :new, :create]
    resources :payment_events, only: [:create]
    get "tenant/payments", to: "tenant_payments#index"
    get "tenant/payments/:id", to: "tenant_payments#show"
    get "tenant/conditions", to: "conditions#index"
    get "tenant/conditions/new", to: "conditions#new"
    post "tenant/conditions", to: "conditions#create"
    get "tenant/conditions/:id", to: "conditions#show"
    resources :maintenance_messages, only: [:create]
    resources :documents, only: [:show]
    get "tenant/leases", to: "tenant_leases#index"
    get "tenant/leases/:id", to: "tenant_leases#show"
    get "tenant/maintenance_requests", to: "maintenance_requests#index"
    get "tenant/maintenance_requests/new", to: "maintenance_requests#new"
    post "tenant/maintenance_requests", to: "maintenance_requests#create"
    get "tenant/maintenance_requests/:id", to: "maintenance_requests#show"
    resources :invitations, only: [:create, :destroy]
    resources :properties, :tenants, except: [:destroy]
    resources :rent_entries, except: [:destroy]
  end
  namespace :patient_portal, path: "patient", as: :patient do
    namespace :care, path: "portal" do
      root "summary#index"
      get "notifications", to: "summary#notifications"
      get "record/:section", to: "records#show", as: :record
      get "help", to: "help#show", as: :help
      get "profile", to: "profiles#show"
      resources :observations, only: [:index, :new, :create]
      resources :appointments, only: [:index, :create]
      resources :treatments, only: [:index, :create]
      resources :billing, only: [:index, :show], controller: "billing"
      resource :identity, only: [:show, :update], controller: "identities"
    end
    root "dashboard#index"
    get "reports", to: "reports#index"
    resource :workspace, only: [:show, :update], controller: "workspaces"
    resources :staff, only: [:index, :create, :update]
    resources :portal_invitations, only: [:create, :destroy]
    get "profile", to: "profiles#show"
    get "patients/:patient_id/chart/:section", to: "charts#show", as: :chart
    post "patients/:patient_id/chart/:section", to: "charts#create"
    resources :patients, except: [:destroy]
    resources :appointments, except: [:show, :destroy]
    get "reception", to: "reception#index"
    resources :intakes, only: [:create]
    resources :observations, only: [:index, :new, :create]
    resources :observation_reviews, only: [:create]
    resources :clinical_releases, only: [:create]
    get "help", to: "help#show", as: :help
    get "measurement_catalog/:measurement_type/edit", to: "measurement_catalog#edit", as: :edit_measurement_setting
    patch "measurement_catalog/:measurement_type", to: "measurement_catalog#update", as: :measurement_setting
    get "measurement_catalog", to: "measurement_catalog#index"
    resources :consultations, only: [:index, :new, :create]
    get "analytics", to: "analytics#index"
    resources :clinic_services, except: [:show, :destroy]
    resources :patient_invoices, except: [:destroy] do
      post :issue, on: :member
      post :void, on: :member
    end
    resources :invoice_lines, only: [:create, :destroy]
    resources :financial_entries, only: [:create]
    resources :treatment_plans, except: [:destroy]
    resources :treatment_goals, only: [:create, :update]
    resources :treatment_activities, only: [:create, :update]
    resources :medication_records, except: [:destroy]
  end
  get "up" => "rails/health#show", as: :rails_health_check

  get "signup", to: "users#new"
  post "signup", to: "users#create"
  get "login", to: "sessions#new"
  post "login", to: "sessions#create"
  delete "logout", to: "sessions#destroy"

  get "customers/sign_in", to: "sessions#new", defaults: { login_context: "customer" }, as: :customers_sign_in
  post "customers/sign_in", to: "sessions#create", defaults: { login_context: "customer" }
  get "customers/sign_up", to: "customer_registrations#new", as: :customers_sign_up
  post "customers/sign_up", to: "customer_registrations#create"
  get "merchants/sign_in", to: "sessions#new", defaults: { login_context: "merchant" }, as: :merchants_sign_in
  post "merchants/sign_in", to: "sessions#create", defaults: { login_context: "merchant" }
  get "merchants/sign_up", to: "merchant_registrations#new", as: :merchants_sign_up
  post "merchants/sign_up", to: "merchant_registrations#create"

  namespace :admin do
    resources :users, only: [:index, :edit, :update]
    get "analytics", to: "analytics#index"
    get "moderation", to: "moderation#index"
    resources :reports, only: [:index, :update]
    resources :moderation_actions, only: [:create]
  end

  get "sales", to: "inventory_history#sales", as: :sales
  get "sales/:id", to: "inventory_history#sale", as: :sale
  get "forecasting", to: "inventory_history#forecasts", as: :forecasting

  resources :purchase_orders, only: [:index, :show, :new, :create, :update]

  namespace :merchant do
    resources :tills, only: [:new, :create, :show] do
      post :close, on: :member
    end
    resources :contacts, except: [:destroy] do
      patch :archive, on: :member
    end
    resources :purchase_orders, only: [:index, :show, :new, :create, :update]
    resources :expenses, except: [:destroy]
    resources :sales, only: [:index, :create, :show]
    root "dashboard#index"
    get "accounts", to: "accounts#index"
    patch "accounts", to: "accounts#update"
    get "catalog", to: "catalog#index"
    resource :profile, only: [:show]
    resources :products, only: [:index, :show, :new, :create, :edit, :update]
    post "products/:id/unit_conversions", to: "products#add_conversion", as: :product_unit_conversions
    post "products/bulk_update", to: "product_operations#bulk_update", as: :product_bulk_update
    post "products/:product_id/duplicate", to: "product_operations#duplicate", as: :product_duplicate
    get "products_export", to: "product_operations#export", as: :products_export
    post "products_import", to: "product_operations#import", as: :products_import
    resources :services, only: [:index, :new, :create, :edit, :update]
    resources :service_bookings, only: [:index, :update] do
      member do
        get :estimate
      end
    end
    resources :conversations, only: [:index]
    resources :shops, only: [:edit, :update]
    resource :account_settings, only: [:edit, :update]
    resources :members, only: [:index, :create, :update, :destroy] do
      member do
        patch :enable
      end
    end
    get "inventory", to: "inventory#index"
    resources :stock_counts, only: [:index, :show, :create, :update] do
      patch :cancel, on: :member
    end
    post "inventory/entries", to: "inventory#entry", as: :inventory_entries
    post "inventory/:id/reservations", to: "reservations#create", as: :inventory_reservations
    patch "inventory/:id/reservations/:reservation_id/release", to: "reservations#release", as: :release_reservation
    get "inventory/:id/movements", to: "inventory#movements", as: :inventory_movements
    post "inventory/:id/transfer", to: "inventory#transfer", as: :inventory_transfer
    patch "inventory/:id", to: "inventory#update", as: :inventory_item
    patch "inventory/products/:product_id/marketplace", to: "inventory#update_marketplace", as: :inventory_product_marketplace
    resources :orders, only: [:index, :update]
    get "analytics", to: "analytics#index"
  end

  namespace :customer do
    resource :profile, only: [:show, :edit, :update]
    resources :orders, only: [:index, :show]
    resources :service_bookings, only: [:index, :update]
    resources :conversations, only: [:index]
    get "analytics", to: "analytics#index"
  end

  resources :products do
    member do
      get :barcode
      get :qr_code
    end
  end
  resources :suppliers
  resources :locations

  get "inventory/help", to: "inventory_help#show", as: :inventory_help
  get "inventory/about", to: "catalog#about", as: :inventory_about
  get "inventory/for-business", to: "catalog#for_business", as: :inventory_for_business
  get "categories", to: "catalog#categories", as: :inventory_categories
  get "stores", to: "catalog#stores", as: :inventory_stores
  get "catalog", to: "catalog#index"
  get "catalog/:id", to: "catalog#show", as: :catalog_product
  get "search", to: "search#index"
  get "merchants/:id", to: "merchants#show", as: :merchant_storefront
  resources :services, only: [:index, :show]
  resources :service_bookings, only: [:create]
  resource :cart, only: [:show, :create, :update, :destroy]
  resource :checkout, only: [:show, :create]
  resources :payments, only: [:create]
  resources :reviews, only: [:create]
  resources :reports, only: [:create]
  resources :notifications, only: [:index, :update]
  resources :conversations, only: [:show, :create]
  post "conversations/:id", to: "conversations#create"
  namespace :webhooks do
    post "payments/manual", to: "payments#create"
    post "payments/:provider", to: "payments#create", as: :provider_payment
  end

  get "dashboard", to: "dashboard#index"
  get "home", to: "home#index"
  case ENV["APP_PRODUCT"]
  when "company" then root "suite#company"
  when "inventory" then root "home#index"
  when "patient" then root "patient_portal/landing#index"
  when "property" then root "property_portal/landing#index"
  else root "home#index"
  end

  get "inventory", to: "inventory#index"
  post "inventory/adjust", to: "inventory#adjust_stock"
end
