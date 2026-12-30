# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_30_150000) do
  create_table "account_memberships", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "user_id", null: false
    t.string "role", null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "role"], name: "index_account_memberships_on_account_id_and_role"
    t.index ["account_id", "user_id"], name: "index_account_memberships_on_account_id_and_user_id", unique: true
    t.index ["account_id"], name: "index_account_memberships_on_account_id"
    t.index ["user_id", "active"], name: "index_account_memberships_on_user_id_and_active"
    t.index ["user_id"], name: "index_account_memberships_on_user_id"
  end

  create_table "accounts", force: :cascade do |t|
    t.string "name", null: false
    t.string "account_type", null: false
    t.string "status", default: "active", null: false
    t.integer "created_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "currency", default: "USD", null: false
    t.index ["account_type"], name: "index_accounts_on_account_type"
    t.index ["created_by_id"], name: "index_accounts_on_created_by_id"
    t.index ["status"], name: "index_accounts_on_status"
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.integer "record_id", null: false
    t.integer "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.integer "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
    t.index ["blob_id"], name: "index_active_storage_variant_records_on_blob_id"
  end

  create_table "appointments", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "patient_id", null: false
    t.datetime "starts_at", null: false
    t.string "practitioner", null: false
    t.string "status", default: "scheduled", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "lock_version", default: 0, null: false
    t.integer "physician_id"
    t.integer "requested_by_id"
    t.integer "follow_up_of_id"
    t.datetime "checked_in_at"
    t.datetime "ready_at"
    t.index ["account_id"], name: "index_appointments_on_account_id"
    t.index ["follow_up_of_id"], name: "index_appointments_on_follow_up_of_id"
    t.index ["id", "patient_id", "account_id"], name: "index_appointment_patient_owner", unique: true
    t.index ["patient_id"], name: "index_appointments_on_patient_id"
    t.index ["physician_id"], name: "index_appointments_on_physician_id"
    t.index ["requested_by_id"], name: "index_appointments_on_requested_by_id"
  end

  create_table "audit_logs", force: :cascade do |t|
    t.integer "actor_id"
    t.string "auditable_type", null: false
    t.integer "auditable_id", null: false
    t.string "action", null: false
    t.text "details"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["action"], name: "index_audit_logs_on_action"
    t.index ["actor_id"], name: "index_audit_logs_on_actor_id"
    t.index ["auditable_type", "auditable_id"], name: "index_audit_logs_on_auditable"
    t.index ["created_at"], name: "index_audit_logs_on_created_at"
  end

  create_table "availability_slots", force: :cascade do |t|
    t.integer "supplier_id", null: false
    t.date "available_date", null: false
    t.time "start_time", null: false
    t.time "end_time", null: false
    t.boolean "booked", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["supplier_id", "available_date"], name: "index_availability_slots_on_supplier_id_and_available_date"
    t.index ["supplier_id"], name: "index_availability_slots_on_supplier_id"
  end

  create_table "business_expense_revisions", force: :cascade do |t|
    t.integer "business_expense_id", null: false
    t.integer "user_id", null: false
    t.integer "version", null: false
    t.text "snapshot", null: false
    t.text "reason", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["business_expense_id", "version"], name: "expense_revision_version", unique: true
    t.index ["business_expense_id"], name: "index_business_expense_revisions_on_business_expense_id"
    t.index ["user_id"], name: "index_business_expense_revisions_on_user_id"
  end

  create_table "business_expenses", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "user_id", null: false
    t.integer "supplier_id"
    t.string "reference", null: false
    t.string "submission_token", null: false
    t.date "expense_date", null: false
    t.string "description", null: false
    t.string "category", null: false
    t.decimal "amount", precision: 14, scale: 2, null: false
    t.string "currency", null: false
    t.string "payee"
    t.text "notes"
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "submission_token"], name: "index_business_expenses_on_account_id_and_submission_token", unique: true
    t.index ["account_id"], name: "index_business_expenses_on_account_id"
    t.index ["reference"], name: "index_business_expenses_on_reference", unique: true
    t.index ["supplier_id"], name: "index_business_expenses_on_supplier_id"
    t.index ["user_id"], name: "index_business_expenses_on_user_id"
    t.check_constraint "amount > 0 AND amount < 100000000", name: "business_expense_amount_valid"
  end

  create_table "cart_items", force: :cascade do |t|
    t.integer "cart_id", null: false
    t.integer "product_id", null: false
    t.integer "quantity", default: 1, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cart_id", "product_id"], name: "index_cart_items_on_cart_id_and_product_id", unique: true
    t.index ["cart_id"], name: "index_cart_items_on_cart_id"
    t.index ["product_id"], name: "index_cart_items_on_product_id"
  end

  create_table "carts", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "status", default: "active", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "customer_account_id"
    t.index ["customer_account_id"], name: "index_carts_on_customer_account_id"
    t.index ["user_id", "status"], name: "index_carts_on_user_id_and_status"
    t.index ["user_id"], name: "index_carts_on_user_id"
  end

  create_table "categories", force: :cascade do |t|
    t.string "name", null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "clinic_memberships", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "user_id", null: false
    t.json "roles", default: [], null: false
    t.boolean "active", default: true, null: false
    t.datetime "invited_at"
    t.datetime "activated_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "requires_existing_password", default: true, null: false
    t.index ["account_id", "user_id"], name: "index_clinic_memberships_on_account_id_and_user_id", unique: true
    t.index ["account_id"], name: "index_clinic_memberships_on_account_id"
    t.index ["user_id"], name: "index_clinic_memberships_on_user_id"
  end

  create_table "clinic_services", force: :cascade do |t|
    t.integer "account_id", null: false
    t.string "identifier", null: false
    t.string "name", null: false
    t.string "category"
    t.text "description"
    t.string "billing_code"
    t.decimal "price", precision: 14, scale: 2, null: false
    t.string "currency", null: false
    t.date "effective_date", null: false
    t.boolean "active", default: true, null: false
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "identifier"], name: "index_clinic_services_on_account_id_and_identifier", unique: true
    t.index ["account_id"], name: "index_clinic_services_on_account_id"
  end

  create_table "clinical_measurement_settings", force: :cascade do |t|
    t.integer "account_id", null: false
    t.string "measurement_type", null: false
    t.string "display_name", null: false
    t.string "category", null: false
    t.string "preferred_unit", null: false
    t.decimal "lower_limit", precision: 24, scale: 8
    t.decimal "upper_limit", precision: 24, scale: 8
    t.string "reference_source"
    t.string "reference_context"
    t.boolean "available", default: true, null: false
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "measurement_type"], name: "practice_measurement_identity", unique: true
    t.index ["account_id"], name: "index_clinical_measurement_settings_on_account_id"
    t.check_constraint "(lower_limit IS NULL AND upper_limit IS NULL) OR (lower_limit IS NOT NULL AND upper_limit IS NOT NULL AND lower_limit <= upper_limit)", name: "practice_reference_order"
  end

  create_table "clinical_releases", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "patient_id", null: false
    t.string "record_type", null: false
    t.integer "record_id", null: false
    t.integer "actor_id", null: false
    t.string "decision", null: false
    t.text "reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "record_version"
    t.index ["account_id"], name: "index_clinical_releases_on_account_id"
    t.index ["actor_id"], name: "index_clinical_releases_on_actor_id"
    t.index ["patient_id"], name: "index_clinical_releases_on_patient_id"
    t.index ["record_type", "record_id"], name: "index_clinical_releases_on_record"
  end

  create_table "clinical_revisions", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "patient_id", null: false
    t.string "record_type", null: false
    t.integer "record_id", null: false
    t.integer "actor_id", null: false
    t.integer "version", null: false
    t.text "snapshot", null: false
    t.text "reason", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_clinical_revisions_on_account_id"
    t.index ["actor_id"], name: "index_clinical_revisions_on_actor_id"
    t.index ["patient_id"], name: "index_clinical_revisions_on_patient_id"
    t.index ["record_type", "record_id", "version"], name: "index_clinical_revision_version", unique: true
    t.index ["record_type", "record_id"], name: "index_clinical_revisions_on_record"
  end

  create_table "consultations", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "patient_id", null: false
    t.integer "author_id", null: false
    t.datetime "occurred_at", null: false
    t.text "notes", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "appointment_id"
    t.integer "previous_id"
    t.string "status", default: "completed", null: false
    t.datetime "started_at"
    t.datetime "completed_at"
    t.text "subjective"
    t.text "objective"
    t.text "assessment"
    t.text "plan_notes"
    t.text "correction_reason"
    t.index ["account_id"], name: "index_consultations_on_account_id"
    t.index ["appointment_id"], name: "index_consultations_on_appointment_id"
    t.index ["author_id"], name: "index_consultations_on_author_id"
    t.index ["id", "patient_id", "account_id"], name: "index_encounter_patient_owner", unique: true
    t.index ["patient_id"], name: "index_consultations_on_patient_id"
    t.index ["previous_id"], name: "index_consultations_on_previous_id", unique: true
    t.check_constraint "previous_id IS NULL OR previous_id < id", name: "consultations_acyclic_history"
  end

  create_table "conversations", force: :cascade do |t|
    t.integer "customer_id", null: false
    t.integer "supplier_id", null: false
    t.integer "order_id"
    t.integer "service_booking_id"
    t.string "subject", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.index ["account_id"], name: "index_conversations_on_account_id"
    t.index ["customer_id", "supplier_id", "order_id", "service_booking_id"], name: "index_conversations_on_participants_and_context"
    t.index ["customer_id"], name: "index_conversations_on_customer_id"
    t.index ["order_id"], name: "index_conversations_on_order_id"
    t.index ["service_booking_id"], name: "index_conversations_on_service_booking_id"
    t.index ["supplier_id"], name: "index_conversations_on_supplier_id"
  end

  create_table "customer_profiles", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "user_id", null: false
    t.string "display_name"
    t.text "preferences"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_customer_profiles_on_account_id", unique: true
    t.index ["user_id"], name: "index_customer_profiles_on_user_id"
  end

  create_table "demand_forecasts", force: :cascade do |t|
    t.integer "product_id", null: false
    t.integer "location_id", null: false
    t.date "forecast_date", null: false
    t.string "period_type", null: false
    t.decimal "predicted_demand", precision: 10, scale: 2
    t.decimal "confidence_score", precision: 5, scale: 4
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["location_id"], name: "index_demand_forecasts_on_location_id"
    t.index ["product_id", "location_id", "forecast_date", "period_type"], name: "index_demand_forecasts_unique", unique: true
    t.index ["product_id"], name: "index_demand_forecasts_on_product_id"
  end

  create_table "inventory_sale_payments", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "location_id", null: false
    t.integer "user_id", null: false
    t.integer "store_sale_id", null: false
    t.integer "inventory_till_session_id", null: false
    t.string "payment_method", null: false
    t.string "request_fingerprint", null: false
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.decimal "tendered", precision: 12, scale: 2, null: false
    t.decimal "change_given", precision: 12, scale: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_inventory_sale_payments_on_account_id"
    t.index ["inventory_till_session_id"], name: "index_inventory_sale_payments_on_inventory_till_session_id"
    t.index ["location_id"], name: "index_inventory_sale_payments_on_location_id"
    t.index ["store_sale_id"], name: "index_inventory_sale_payments_on_store_sale_id", unique: true
    t.index ["user_id"], name: "index_inventory_sale_payments_on_user_id"
    t.check_constraint "amount >= 0 AND tendered >= amount AND change_given = tendered - amount AND payment_method IN ('cash', 'card', 'mobile_money') AND (payment_method = 'cash' OR change_given = 0)", name: "inventory_payment_balances"
  end

  create_table "inventory_till_counts", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "location_id", null: false
    t.integer "user_id", null: false
    t.integer "inventory_till_session_id", null: false
    t.decimal "net_cash_sales", precision: 12, scale: 2, null: false
    t.decimal "cash_added", precision: 12, scale: 2, null: false
    t.decimal "cash_removed", precision: 12, scale: 2, null: false
    t.decimal "expected_cash", precision: 12, scale: 2, null: false
    t.decimal "counted_cash", precision: 12, scale: 2, null: false
    t.decimal "variance", precision: 12, scale: 2, null: false
    t.datetime "counted_at", null: false
    t.string "submission_token", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_inventory_till_counts_on_account_id"
    t.index ["inventory_till_session_id"], name: "index_inventory_till_counts_on_inventory_till_session_id", unique: true
    t.index ["location_id"], name: "index_inventory_till_counts_on_location_id"
    t.index ["user_id"], name: "index_inventory_till_counts_on_user_id"
    t.check_constraint "cash_added >= 0 AND cash_removed >= 0 AND counted_cash >= 0 AND net_cash_sales >= 0 AND expected_cash >= 0 AND variance = counted_cash - expected_cash", name: "inventory_count_balances"
  end

  create_table "inventory_till_sessions", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "location_id", null: false
    t.integer "user_id", null: false
    t.decimal "opening_float", precision: 12, scale: 2, null: false
    t.datetime "opened_at", null: false
    t.string "submission_token", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "submission_token"], name: "idx_inventory_till_open_token", unique: true
    t.index ["account_id"], name: "index_inventory_till_sessions_on_account_id"
    t.index ["id", "account_id", "location_id", "user_id"], name: "idx_inventory_till_identity", unique: true
    t.index ["location_id"], name: "index_inventory_till_sessions_on_location_id"
    t.index ["user_id"], name: "index_inventory_till_sessions_on_user_id"
    t.check_constraint "opening_float >= 0", name: "inventory_float_nonnegative"
  end

  create_table "locations", force: :cascade do |t|
    t.string "name", null: false
    t.text "address"
    t.integer "manager_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.index ["account_id"], name: "index_locations_on_account_id"
    t.index ["manager_id"], name: "index_locations_on_manager_id"
  end

  create_table "maintenance_messages", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "maintenance_request_id", null: false
    t.integer "author_id", null: false
    t.text "body", null: false
    t.boolean "internal", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_maintenance_messages_on_account_id"
    t.index ["author_id"], name: "index_maintenance_messages_on_author_id"
    t.index ["maintenance_request_id"], name: "index_maintenance_messages_on_maintenance_request_id"
  end

  create_table "maintenance_requests", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "property_id", null: false
    t.integer "tenant_id"
    t.integer "reporter_id", null: false
    t.integer "responsible_user_id"
    t.string "title", null: false
    t.text "description", null: false
    t.string "category", default: "general", null: false
    t.date "reported_on", null: false
    t.string "contact_channel", null: false
    t.string "status", default: "submitted", null: false
    t.date "resolved_on"
    t.text "resolution_notes"
    t.text "internal_notes"
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "property_unit_id"
    t.index ["account_id"], name: "index_maintenance_requests_on_account_id"
    t.index ["id", "property_id", "account_id"], name: "index_maintenance_property_owner", unique: true
    t.index ["property_id"], name: "index_maintenance_requests_on_property_id"
    t.index ["property_unit_id"], name: "index_maintenance_requests_on_property_unit_id"
    t.index ["reporter_id"], name: "index_maintenance_requests_on_reporter_id"
    t.index ["responsible_user_id"], name: "index_maintenance_requests_on_responsible_user_id"
    t.index ["tenant_id"], name: "index_maintenance_requests_on_tenant_id"
  end

  create_table "marketplace_listings", force: :cascade do |t|
    t.integer "account_id"
    t.integer "product_id"
    t.integer "service_listing_id"
    t.string "title", null: false
    t.text "public_description"
    t.decimal "public_price", precision: 10, scale: 2
    t.decimal "sale_price", precision: 10, scale: 2
    t.string "status", default: "draft", null: false
    t.string "visibility", default: "private", null: false
    t.string "listing_type", default: "product", null: false
    t.text "seo_keywords"
    t.boolean "shipping_eligible", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "availability", default: "available", null: false
    t.text "search_tags"
    t.string "featured_media_url"
    t.index ["account_id"], name: "index_marketplace_listings_on_account_id"
    t.index ["product_id"], name: "index_marketplace_listings_on_product_id", unique: true
    t.index ["service_listing_id"], name: "index_marketplace_listings_on_service_listing_id", unique: true
    t.index ["status", "visibility", "listing_type"], name: "index_marketplace_listings_on_public_discovery"
    t.index ["status"], name: "index_marketplace_listings_on_status"
    t.index ["visibility"], name: "index_marketplace_listings_on_visibility"
  end

  create_table "medication_records", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "patient_id", null: false
    t.integer "consultation_id"
    t.integer "treatment_plan_id"
    t.integer "prescriber_id", null: false
    t.integer "recorder_id", null: false
    t.string "name"
    t.string "generic_name"
    t.string "brand_name"
    t.string "strength"
    t.string "dose"
    t.string "dose_unit"
    t.string "route"
    t.string "frequency"
    t.string "formulation"
    t.string "indication"
    t.date "start_date", null: false
    t.date "end_date"
    t.date "refill_date"
    t.decimal "quantity_supplied", precision: 16, scale: 4
    t.integer "days_supplied"
    t.string "status", default: "active", null: false
    t.text "patient_instructions"
    t.text "notes"
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_medication_records_on_account_id"
    t.index ["consultation_id"], name: "index_medication_records_on_consultation_id"
    t.index ["patient_id"], name: "index_medication_records_on_patient_id"
    t.index ["prescriber_id"], name: "index_medication_records_on_prescriber_id"
    t.index ["recorder_id"], name: "index_medication_records_on_recorder_id"
    t.index ["treatment_plan_id"], name: "index_medication_records_on_treatment_plan_id"
  end

  create_table "merchant_customers", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "platform_user_id"
    t.string "name", null: false
    t.string "phone"
    t.string "email"
    t.text "address"
    t.text "notes"
    t.datetime "archived_at"
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "email"], name: "index_merchant_customers_on_account_id_and_email", unique: true
    t.index ["account_id"], name: "index_merchant_customers_on_account_id"
    t.index ["platform_user_id"], name: "index_merchant_customers_on_platform_user_id"
  end

  create_table "merchant_profiles", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "supplier_id"
    t.string "display_name", null: false
    t.text "description"
    t.string "slug"
    t.string "status", default: "draft", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "default_listing_status", default: "draft", null: false
    t.string "default_inventory_policy", default: "track_stock", null: false
    t.integer "default_fulfillment_days", default: 3, null: false
    t.string "location"
    t.string "company_size"
    t.text "contact_information"
    t.string "business_category"
    t.text "permits_and_licenses"
    t.text "controlled_goods_notes"
    t.index ["account_id"], name: "index_merchant_profiles_on_account_id", unique: true
    t.index ["slug"], name: "index_merchant_profiles_on_slug", unique: true
    t.index ["status"], name: "index_merchant_profiles_on_status"
    t.index ["supplier_id"], name: "index_merchant_profiles_on_supplier_id", unique: true
  end

  create_table "messages", force: :cascade do |t|
    t.integer "conversation_id", null: false
    t.integer "sender_id", null: false
    t.text "body", null: false
    t.datetime "read_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["conversation_id", "read_at"], name: "index_messages_on_conversation_id_and_read_at"
    t.index ["conversation_id"], name: "index_messages_on_conversation_id"
    t.index ["sender_id", "read_at"], name: "index_messages_on_sender_and_read_at"
    t.index ["sender_id"], name: "index_messages_on_sender_id"
  end

  create_table "moderation_actions", force: :cascade do |t|
    t.integer "actor_id", null: false
    t.string "moderatable_type", null: false
    t.integer "moderatable_id", null: false
    t.string "action_name", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["action_name"], name: "index_moderation_actions_on_action_name"
    t.index ["actor_id"], name: "index_moderation_actions_on_actor_id"
    t.index ["moderatable_type", "moderatable_id"], name: "index_moderation_actions_on_moderatable"
  end

  create_table "notifications", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "event_type", null: false
    t.string "title", null: false
    t.text "body"
    t.datetime "read_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.index ["account_id"], name: "index_notifications_on_account_id"
    t.index ["user_id", "read_at"], name: "index_notifications_on_user_id_and_read_at"
    t.index ["user_id"], name: "index_notifications_on_user_id"
  end

  create_table "observation_reviews", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "patient_id", null: false
    t.integer "patient_observation_id", null: false
    t.integer "reviewer_id", null: false
    t.string "status", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_observation_reviews_on_account_id"
    t.index ["patient_id"], name: "index_observation_reviews_on_patient_id"
    t.index ["patient_observation_id"], name: "index_observation_reviews_on_patient_observation_id"
    t.index ["reviewer_id"], name: "index_observation_reviews_on_reviewer_id"
  end

  create_table "order_items", force: :cascade do |t|
    t.integer "order_id", null: false
    t.integer "product_id", null: false
    t.integer "supplier_id", null: false
    t.integer "quantity", null: false
    t.decimal "unit_price", precision: 10, scale: 2, default: "0.0", null: false
    t.decimal "total_amount", precision: 10, scale: 2, default: "0.0", null: false
    t.string "fulfillment_status", default: "pending", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "tracking_carrier"
    t.string "tracking_number"
    t.text "merchant_notes"
    t.datetime "shipped_at"
    t.datetime "delivered_at"
    t.integer "account_id"
    t.datetime "stock_confirmed_at"
    t.integer "shipped_quantity", default: 0, null: false
    t.integer "cancelled_quantity", default: 0, null: false
    t.index ["account_id"], name: "index_order_items_on_account_id"
    t.index ["order_id"], name: "index_order_items_on_order_id"
    t.index ["product_id"], name: "index_order_items_on_product_id"
    t.index ["supplier_id", "fulfillment_status"], name: "index_order_items_on_supplier_id_and_fulfillment_status"
    t.index ["supplier_id"], name: "index_order_items_on_supplier_id"
    t.index ["tracking_number"], name: "index_order_items_on_tracking_number"
  end

  create_table "orders", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "order_number", null: false
    t.string "status", default: "pending", null: false
    t.decimal "total_amount", precision: 10, scale: 2, default: "0.0", null: false
    t.datetime "submitted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "customer_account_id"
    t.string "currency", default: "USD", null: false
    t.index ["customer_account_id"], name: "index_orders_on_customer_account_id"
    t.index ["order_number"], name: "index_orders_on_order_number", unique: true
    t.index ["user_id", "status"], name: "index_orders_on_user_id_and_status"
    t.index ["user_id"], name: "index_orders_on_user_id"
  end

  create_table "patient_accesses", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "patient_id", null: false
    t.integer "user_id", null: false
    t.boolean "active", default: false, null: false
    t.datetime "invited_at"
    t.datetime "activated_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "requires_existing_password", default: true, null: false
    t.index ["account_id", "user_id"], name: "index_active_patient_account_identity", unique: true, where: "active = TRUE"
    t.index ["account_id"], name: "index_patient_accesses_on_account_id"
    t.index ["patient_id"], name: "index_active_patient_identity", unique: true, where: "active = TRUE"
    t.index ["patient_id"], name: "index_patient_accesses_on_patient_id"
    t.index ["user_id"], name: "index_patient_accesses_on_user_id"
  end

  create_table "patient_financial_entries", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "patient_id", null: false
    t.integer "patient_invoice_id", null: false
    t.integer "recorder_id", null: false
    t.integer "reversal_of_id"
    t.string "entry_type", null: false
    t.decimal "amount", precision: 14, scale: 2, null: false
    t.string "currency", null: false
    t.date "entry_date", null: false
    t.string "payment_method"
    t.string "reference"
    t.string "submission_token", null: false
    t.text "reason", null: false
    t.text "internal_notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "submission_token"], name: "index_clinic_financial_retry", unique: true
    t.index ["account_id"], name: "index_patient_financial_entries_on_account_id"
    t.index ["patient_id"], name: "index_patient_financial_entries_on_patient_id"
    t.index ["patient_invoice_id"], name: "index_patient_financial_entries_on_patient_invoice_id"
    t.index ["recorder_id"], name: "index_patient_financial_entries_on_recorder_id"
    t.index ["reversal_of_id"], name: "index_clinic_single_reversal", unique: true, where: "reversal_of_id IS NOT NULL"
    t.index ["reversal_of_id"], name: "index_patient_financial_entries_on_reversal_of_id"
    t.check_constraint "amount > 0", name: "clinical_financial_amount_positive"
  end

  create_table "patient_intakes", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "patient_id", null: false
    t.integer "appointment_id", null: false
    t.integer "recorder_id", null: false
    t.string "intake_type", null: false
    t.text "chief_complaint", null: false
    t.text "symptoms"
    t.text "arrival_notes"
    t.datetime "recorded_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_patient_intakes_on_account_id"
    t.index ["appointment_id"], name: "index_patient_intakes_on_appointment_id"
    t.index ["patient_id"], name: "index_patient_intakes_on_patient_id"
    t.index ["recorder_id"], name: "index_patient_intakes_on_recorder_id"
  end

  create_table "patient_invoice_lines", force: :cascade do |t|
    t.integer "patient_invoice_id", null: false
    t.integer "clinic_service_id"
    t.string "description", null: false
    t.decimal "quantity", precision: 12, scale: 4, null: false
    t.decimal "unit_price", precision: 14, scale: 4, null: false
    t.decimal "amount", precision: 14, scale: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["clinic_service_id"], name: "index_patient_invoice_lines_on_clinic_service_id"
    t.index ["patient_invoice_id"], name: "index_patient_invoice_lines_on_patient_invoice_id"
  end

  create_table "patient_invoices", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "patient_id", null: false
    t.integer "appointment_id"
    t.integer "consultation_id"
    t.integer "recorder_id", null: false
    t.string "identifier", null: false
    t.string "currency", null: false
    t.date "invoice_date", null: false
    t.date "due_date", null: false
    t.string "status", default: "draft", null: false
    t.decimal "discount", precision: 14, scale: 2, default: "0.0", null: false
    t.decimal "tax_rate", precision: 7, scale: 4, default: "0.0", null: false
    t.decimal "subtotal", precision: 14, scale: 2, default: "0.0", null: false
    t.decimal "tax_amount", precision: 14, scale: 2, default: "0.0", null: false
    t.decimal "total", precision: 14, scale: 2, default: "0.0", null: false
    t.text "patient_notes"
    t.text "internal_notes"
    t.datetime "issued_at"
    t.datetime "voided_at"
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_patient_invoices_on_account_id"
    t.index ["appointment_id"], name: "index_patient_invoices_on_appointment_id"
    t.index ["consultation_id"], name: "index_patient_invoices_on_consultation_id"
    t.index ["id", "patient_id", "account_id"], name: "index_invoice_patient_owner", unique: true
    t.index ["identifier"], name: "index_patient_invoices_on_identifier", unique: true
    t.index ["patient_id"], name: "index_patient_invoices_on_patient_id"
    t.index ["recorder_id"], name: "index_patient_invoices_on_recorder_id"
    t.check_constraint "discount >= 0 AND tax_rate >= 0 AND tax_rate <= 100 AND total >= 0", name: "clinical_invoice_nonnegative"
  end

  create_table "patient_observations", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "patient_id", null: false
    t.integer "recorder_id", null: false
    t.integer "previous_id"
    t.string "measurement_type", null: false
    t.string "value", null: false
    t.string "unit", null: false
    t.datetime "observed_at", null: false
    t.string "source", null: false
    t.text "notes"
    t.text "correction_reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "original_value", null: false
    t.string "original_unit", null: false
    t.string "normalized_value"
    t.string "normalized_unit"
    t.string "normalization_method"
    t.boolean "patient_reported", default: false, null: false
    t.string "reference_interval"
    t.text "collection_context"
    t.string "specimen_type"
    t.string "device_method"
    t.integer "consultation_id"
    t.integer "appointment_id"
    t.integer "medication_record_id"
    t.index ["account_id"], name: "index_patient_observations_on_account_id"
    t.index ["appointment_id"], name: "index_patient_observations_on_appointment_id"
    t.index ["consultation_id"], name: "index_patient_observations_on_consultation_id"
    t.index ["id", "patient_id", "account_id"], name: "index_observation_patient_owner", unique: true
    t.index ["medication_record_id"], name: "index_patient_observations_on_medication_record_id"
    t.index ["patient_id", "measurement_type", "observed_at"], name: "index_patient_measurement_history"
    t.index ["patient_id"], name: "index_patient_observations_on_patient_id"
    t.index ["previous_id"], name: "index_patient_observations_on_previous_id", unique: true
    t.index ["recorder_id"], name: "index_patient_observations_on_recorder_id"
    t.check_constraint "original_value = value AND original_unit = unit", name: "observation_original_preserved"
    t.check_constraint "previous_id IS NULL OR previous_id < id", name: "patient_observations_acyclic_history"
  end

  create_table "patients", force: :cascade do |t|
    t.integer "account_id", null: false
    t.string "name", null: false
    t.date "date_of_birth"
    t.string "phone"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "lock_version", default: 0, null: false
    t.string "identifier", null: false
    t.boolean "active", default: true, null: false
    t.string "normalized_name"
    t.string "normalized_phone"
    t.index ["account_id", "normalized_name", "date_of_birth"], name: "index_clinic_patient_duplicate_names"
    t.index ["account_id", "normalized_phone"], name: "index_clinic_patient_duplicate_phones"
    t.index ["account_id"], name: "index_patients_on_account_id"
    t.index ["id", "account_id"], name: "index_patients_on_id_and_account_id", unique: true
    t.index ["identifier"], name: "index_patients_on_identifier", unique: true
  end

  create_table "payments", force: :cascade do |t|
    t.integer "order_id", null: false
    t.string "provider", default: "manual", null: false
    t.string "provider_reference"
    t.decimal "amount", precision: 10, scale: 2, null: false
    t.string "currency", default: "USD", null: false
    t.string "status", default: "pending", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["order_id"], name: "index_payments_on_order_id"
    t.index ["provider", "provider_reference"], name: "index_payments_on_provider_and_provider_reference", unique: true
    t.index ["status"], name: "index_payments_on_status"
  end

  create_table "products", force: :cascade do |t|
    t.string "name", null: false
    t.string "sku", null: false
    t.text "description"
    t.decimal "unit_cost", precision: 10, scale: 2
    t.decimal "selling_price", precision: 10, scale: 2
    t.integer "reorder_point", default: 10
    t.integer "lead_time_days", default: 7
    t.integer "category_id", null: false
    t.integer "supplier_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "marketplace_status", default: "draft", null: false
    t.string "listing_scope", default: "both", null: false
    t.text "search_tags"
    t.string "barcode_value"
    t.datetime "discarded_at"
    t.integer "account_id"
    t.index ["account_id"], name: "index_products_on_account_id"
    t.index ["barcode_value"], name: "index_products_on_barcode_value", unique: true
    t.index ["category_id", "marketplace_status"], name: "index_products_on_category_and_marketplace_status"
    t.index ["category_id"], name: "index_products_on_category_id"
    t.index ["discarded_at"], name: "index_products_on_discarded_at"
    t.index ["listing_scope"], name: "index_products_on_listing_scope"
    t.index ["marketplace_status", "listing_scope", "supplier_id"], name: "index_products_on_marketplace_discovery"
    t.index ["marketplace_status"], name: "index_products_on_marketplace_status"
    t.index ["sku"], name: "index_products_on_sku", unique: true
    t.index ["supplier_id"], name: "index_products_on_supplier_id"
  end

  create_table "properties", force: :cascade do |t|
    t.integer "account_id", null: false
    t.string "name", null: false
    t.string "address"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "lock_version", default: 0, null: false
    t.string "identifier", null: false
    t.string "property_type", default: "other", null: false
    t.string "unit_number"
    t.string "responsible_person"
    t.string "occupancy_status", default: "unknown", null: false
    t.text "description"
    t.text "notes"
    t.boolean "archived", default: false, null: false
    t.index ["account_id"], name: "index_properties_on_account_id"
    t.index ["id", "account_id"], name: "index_properties_on_id_and_account_id", unique: true
    t.index ["identifier"], name: "index_properties_on_identifier", unique: true
  end

  create_table "property_conditions", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "property_id", null: false
    t.integer "tenant_id"
    t.integer "property_lease_id"
    t.integer "previous_id"
    t.integer "reporter_id", null: false
    t.date "inspection_date", null: false
    t.string "record_type", null: false
    t.string "area", null: false
    t.string "item"
    t.string "condition", null: false
    t.text "description", null: false
    t.text "damage_description"
    t.text "notes"
    t.text "internal_notes"
    t.string "repair_status", default: "not_applicable", null: false
    t.decimal "repair_cost", precision: 12, scale: 2
    t.boolean "tenant_reported", default: false, null: false
    t.boolean "released_to_tenants", default: false, null: false
    t.text "follow_up_reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "property_unit_id"
    t.index ["account_id"], name: "index_property_conditions_on_account_id"
    t.index ["id", "property_id", "account_id"], name: "index_property_condition_owner", unique: true
    t.index ["previous_id"], name: "index_property_conditions_on_previous_id"
    t.index ["property_id"], name: "index_property_conditions_on_property_id"
    t.index ["property_lease_id"], name: "index_property_conditions_on_property_lease_id"
    t.index ["property_unit_id"], name: "index_property_conditions_on_property_unit_id"
    t.index ["reporter_id"], name: "index_property_conditions_on_reporter_id"
    t.index ["tenant_id"], name: "index_property_conditions_on_tenant_id"
    t.check_constraint "previous_id IS NULL OR previous_id < id", name: "property_condition_acyclic"
  end

  create_table "property_documents", force: :cascade do |t|
    t.integer "account_id", null: false
    t.string "record_type", null: false
    t.integer "record_id", null: false
    t.integer "uploader_id", null: false
    t.string "label"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_property_documents_on_account_id"
    t.index ["record_type", "record_id"], name: "index_property_documents_on_record"
    t.index ["uploader_id"], name: "index_property_documents_on_uploader_id"
  end

  create_table "property_lease_tenants", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "property_lease_id", null: false
    t.integer "tenant_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_property_lease_tenants_on_account_id"
    t.index ["property_lease_id", "tenant_id"], name: "index_lease_tenancy_unique", unique: true
    t.index ["property_lease_id"], name: "index_property_lease_tenants_on_property_lease_id"
    t.index ["tenant_id"], name: "index_property_lease_tenants_on_tenant_id"
  end

  create_table "property_leases", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "property_id", null: false
    t.integer "previous_id"
    t.string "identifier", null: false
    t.date "start_date", null: false
    t.date "end_date", null: false
    t.decimal "monthly_rent", precision: 12, scale: 2, null: false
    t.decimal "security_deposit", precision: 12, scale: 2, default: "0.0", null: false
    t.string "currency", null: false
    t.integer "rent_due_day", default: 1, null: false
    t.string "status", default: "draft", null: false
    t.boolean "released_to_tenants", default: false, null: false
    t.text "notes"
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "property_unit_id"
    t.index ["account_id"], name: "index_property_leases_on_account_id"
    t.index ["id", "property_id", "account_id"], name: "index_lease_property_owner", unique: true
    t.index ["identifier"], name: "index_property_leases_on_identifier", unique: true
    t.index ["previous_id"], name: "index_property_leases_on_previous_id"
    t.index ["property_id"], name: "index_property_leases_on_property_id"
    t.index ["property_unit_id"], name: "index_property_leases_on_property_unit_id"
  end

  create_table "property_memberships", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "user_id", null: false
    t.boolean "active", default: true, null: false
    t.datetime "invited_at"
    t.datetime "activated_at"
    t.boolean "requires_existing_password", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "user_id"], name: "index_property_memberships_on_account_id_and_user_id", unique: true
    t.index ["account_id"], name: "index_property_memberships_on_account_id"
    t.index ["user_id"], name: "index_property_memberships_on_user_id"
  end

  create_table "property_payment_events", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "tenant_id", null: false
    t.integer "property_id", null: false
    t.integer "rent_entry_id", null: false
    t.integer "recorder_id"
    t.string "event_type", null: false
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.string "currency", null: false
    t.date "received_on"
    t.string "payment_method"
    t.string "reference"
    t.string "submission_token"
    t.text "reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "submission_token"], name: "index_property_receipt_token", unique: true, where: "submission_token IS NOT NULL"
    t.index ["account_id"], name: "index_property_payment_events_on_account_id"
    t.index ["property_id"], name: "index_property_payment_events_on_property_id"
    t.index ["recorder_id"], name: "index_property_payment_events_on_recorder_id"
    t.index ["rent_entry_id"], name: "index_property_payment_events_on_rent_entry_id"
    t.index ["tenant_id"], name: "index_property_payment_events_on_tenant_id"
  end

  create_table "property_units", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "property_id", null: false
    t.string "identifier", null: false
    t.string "name", null: false
    t.string "occupancy_status", default: "unknown", null: false
    t.decimal "rental_amount", precision: 12, scale: 2
    t.boolean "standalone", default: false, null: false
    t.boolean "default_unit", default: false, null: false
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_property_units_on_account_id"
    t.index ["id", "property_id", "account_id"], name: "property_unit_identity", unique: true
    t.index ["identifier"], name: "index_property_units_on_identifier", unique: true
    t.index ["property_id", "name"], name: "index_property_units_on_property_id_and_name", unique: true
    t.index ["property_id"], name: "index_property_units_on_property_id"
    t.index ["property_id"], name: "one_default_property_unit", unique: true, where: "default_unit = true"
    t.check_constraint "occupancy_status IN ('occupied','vacant','unknown')", name: "unit_occupancy_valid"
    t.check_constraint "rental_amount IS NULL OR (rental_amount >= 0 AND rental_amount < 10000000000)", name: "unit_rent_valid"
  end

  create_table "purchase_order_items", force: :cascade do |t|
    t.integer "purchase_order_id", null: false
    t.integer "product_id", null: false
    t.integer "quantity", null: false
    t.decimal "unit_cost", precision: 10, scale: 2
    t.decimal "total_cost", precision: 10, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_purchase_order_items_on_product_id"
    t.index ["purchase_order_id"], name: "index_purchase_order_items_on_purchase_order_id"
  end

  create_table "purchase_orders", force: :cascade do |t|
    t.integer "supplier_id", null: false
    t.integer "user_id", null: false
    t.string "order_number", null: false
    t.string "status", default: "pending"
    t.date "order_date", null: false
    t.date "expected_delivery_date"
    t.decimal "total_amount", precision: 10, scale: 2, default: "0.0"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.integer "received_location_id"
    t.datetime "received_at"
    t.string "receipt_token"
    t.string "currency", null: false
    t.integer "receiving_location_id"
    t.index ["account_id"], name: "index_purchase_orders_on_account_id"
    t.index ["order_number"], name: "index_purchase_orders_on_order_number", unique: true
    t.index ["received_location_id"], name: "index_purchase_orders_on_received_location_id"
    t.index ["receiving_location_id"], name: "index_purchase_orders_on_receiving_location_id"
    t.index ["supplier_id"], name: "index_purchase_orders_on_supplier_id"
    t.index ["user_id"], name: "index_purchase_orders_on_user_id"
  end

  create_table "purchase_receipt_lines", force: :cascade do |t|
    t.integer "purchase_receipt_id", null: false
    t.integer "purchase_order_item_id", null: false
    t.integer "quantity", null: false
    t.decimal "unit_cost", precision: 14, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["purchase_order_item_id"], name: "index_purchase_receipt_lines_on_purchase_order_item_id"
    t.index ["purchase_receipt_id", "purchase_order_item_id"], name: "purchase_receipt_line_unique", unique: true
    t.index ["purchase_receipt_id"], name: "index_purchase_receipt_lines_on_purchase_receipt_id"
    t.check_constraint "quantity > 0", name: "purchase_receipt_quantity_positive"
  end

  create_table "purchase_receipts", force: :cascade do |t|
    t.integer "purchase_order_id", null: false
    t.integer "account_id"
    t.integer "location_id", null: false
    t.integer "user_id", null: false
    t.string "reference", null: false
    t.string "submission_token", null: false
    t.string "request_fingerprint", null: false
    t.datetime "received_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_purchase_receipts_on_account_id"
    t.index ["location_id"], name: "index_purchase_receipts_on_location_id"
    t.index ["purchase_order_id", "submission_token"], name: "purchase_receipt_retry", unique: true
    t.index ["purchase_order_id"], name: "index_purchase_receipts_on_purchase_order_id"
    t.index ["reference"], name: "index_purchase_receipts_on_reference", unique: true
    t.index ["user_id"], name: "index_purchase_receipts_on_user_id"
  end

  create_table "rent_entries", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "tenant_id", null: false
    t.date "period", null: false
    t.decimal "amount_due", precision: 12, scale: 2, null: false
    t.decimal "amount_paid", precision: 12, scale: 2, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "lock_version", default: 0, null: false
    t.integer "property_id", null: false
    t.integer "property_lease_id"
    t.string "charge_type", default: "rent", null: false
    t.string "currency", null: false
    t.date "due_on"
    t.text "notes"
    t.integer "property_unit_id"
    t.index ["account_id"], name: "index_rent_entries_on_account_id"
    t.index ["id", "tenant_id", "account_id", "property_id"], name: "index_rent_entry_owner", unique: true
    t.index ["property_id"], name: "index_rent_entries_on_property_id"
    t.index ["property_lease_id"], name: "index_rent_entries_on_property_lease_id"
    t.index ["property_unit_id"], name: "index_rent_entries_on_property_unit_id"
    t.index ["tenant_id", "period", "charge_type"], name: "index_property_charge_period", unique: true
    t.index ["tenant_id"], name: "index_rent_entries_on_tenant_id"
    t.check_constraint "amount_due >= 0 AND amount_paid >= 0 AND amount_paid <= amount_due", name: "rent_valid_amounts"
  end

  create_table "reports", force: :cascade do |t|
    t.integer "reporter_id", null: false
    t.string "reportable_type", null: false
    t.integer "reportable_id", null: false
    t.string "reason", null: false
    t.text "details"
    t.string "status", default: "open", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.index ["account_id"], name: "index_reports_on_account_id"
    t.index ["reportable_type", "reportable_id", "status"], name: "index_reports_on_reportable_type_and_reportable_id_and_status"
    t.index ["reportable_type", "reportable_id"], name: "index_reports_on_reportable"
    t.index ["reporter_id"], name: "index_reports_on_reporter_id"
    t.index ["status"], name: "index_reports_on_status"
  end

  create_table "reviews", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "product_id"
    t.integer "supplier_id", null: false
    t.integer "order_item_id"
    t.integer "rating", null: false
    t.text "body"
    t.string "status", default: "published", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "service_listing_id"
    t.datetime "discarded_at"
    t.integer "account_id"
    t.index ["account_id"], name: "index_reviews_on_account_id"
    t.index ["discarded_at"], name: "index_reviews_on_discarded_at"
    t.index ["order_item_id"], name: "index_reviews_on_order_item_id"
    t.index ["product_id", "status"], name: "index_reviews_on_product_id_and_status"
    t.index ["product_id"], name: "index_reviews_on_product_id"
    t.index ["service_listing_id"], name: "index_reviews_on_service_listing_id"
    t.index ["status", "rating"], name: "index_reviews_on_status_and_rating"
    t.index ["supplier_id", "status"], name: "index_reviews_on_supplier_id_and_status"
    t.index ["supplier_id"], name: "index_reviews_on_supplier_id"
    t.index ["user_id", "order_item_id"], name: "index_reviews_on_user_id_and_order_item_id", unique: true
    t.index ["user_id"], name: "index_reviews_on_user_id"
  end

  create_table "sales_transactions", force: :cascade do |t|
    t.integer "product_id", null: false
    t.integer "location_id", null: false
    t.integer "user_id", null: false
    t.string "customer_name"
    t.integer "quantity", null: false
    t.decimal "unit_price", precision: 10, scale: 2
    t.decimal "total_amount", precision: 10, scale: 2
    t.datetime "transaction_date", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "store_sale_id"
    t.string "product_name"
    t.string "product_sku"
    t.index ["location_id"], name: "index_sales_transactions_on_location_id"
    t.index ["product_id"], name: "index_sales_transactions_on_product_id"
    t.index ["store_sale_id", "product_id"], name: "index_sales_transactions_on_store_sale_id_and_product_id", unique: true
    t.index ["store_sale_id"], name: "index_sales_transactions_on_store_sale_id"
    t.index ["user_id"], name: "index_sales_transactions_on_user_id"
  end

  create_table "service_booking_items", force: :cascade do |t|
    t.integer "service_booking_id", null: false
    t.integer "service_listing_id", null: false
    t.decimal "quoted_price", precision: 10, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["service_booking_id"], name: "index_service_booking_items_on_service_booking_id"
    t.index ["service_listing_id"], name: "index_service_booking_items_on_service_listing_id"
  end

  create_table "service_bookings", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "supplier_id", null: false
    t.string "booking_number", null: false
    t.string "status", default: "requested", null: false
    t.date "scheduled_date"
    t.time "scheduled_time"
    t.integer "duration_minutes"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.index ["account_id"], name: "index_service_bookings_on_account_id"
    t.index ["booking_number"], name: "index_service_bookings_on_booking_number", unique: true
    t.index ["status", "scheduled_date"], name: "index_service_bookings_on_status_and_scheduled_date"
    t.index ["supplier_id", "status"], name: "index_service_bookings_on_supplier_id_and_status"
    t.index ["supplier_id"], name: "index_service_bookings_on_supplier_id"
    t.index ["user_id", "status"], name: "index_service_bookings_on_user_id_and_status"
    t.index ["user_id"], name: "index_service_bookings_on_user_id"
  end

  create_table "service_listings", force: :cascade do |t|
    t.integer "supplier_id", null: false
    t.string "name", null: false
    t.string "service_category", null: false
    t.text "description"
    t.decimal "starting_price", precision: 10, scale: 2
    t.string "image_url"
    t.string "status", default: "draft", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "search_tags"
    t.datetime "discarded_at"
    t.integer "account_id"
    t.string "visibility", default: "public", null: false
    t.index ["account_id"], name: "index_service_listings_on_account_id"
    t.index ["discarded_at"], name: "index_service_listings_on_discarded_at"
    t.index ["service_category"], name: "index_service_listings_on_service_category"
    t.index ["status", "service_category", "supplier_id"], name: "index_services_on_discovery_fields"
    t.index ["supplier_id", "status"], name: "index_service_listings_on_supplier_id_and_status"
    t.index ["supplier_id"], name: "index_service_listings_on_supplier_id"
  end

  create_table "stock_count_lines", force: :cascade do |t|
    t.integer "stock_count_id", null: false
    t.integer "stock_level_id", null: false
    t.integer "stock_movement_id"
    t.datetime "level_updated_at", null: false
    t.integer "expected", null: false
    t.integer "observed"
    t.index ["stock_count_id", "stock_level_id"], name: "index_stock_count_lines_on_stock_count_id_and_stock_level_id", unique: true
    t.index ["stock_count_id"], name: "index_stock_count_lines_on_stock_count_id"
    t.index ["stock_level_id"], name: "index_stock_count_lines_on_stock_level_id"
    t.index ["stock_movement_id"], name: "index_stock_count_lines_on_stock_movement_id", unique: true
  end

  create_table "stock_counts", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "location_id", null: false
    t.integer "user_id", null: false
    t.integer "posted_by_id"
    t.string "status", default: "open", null: false
    t.text "reason"
    t.datetime "posted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_stock_counts_on_account_id"
    t.index ["location_id"], name: "index_stock_counts_on_location_id"
    t.index ["posted_by_id"], name: "index_stock_counts_on_posted_by_id"
    t.index ["user_id"], name: "index_stock_counts_on_user_id"
  end

  create_table "stock_levels", force: :cascade do |t|
    t.integer "product_id", null: false
    t.integer "location_id", null: false
    t.integer "current_quantity", default: 0
    t.integer "reserved_quantity", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.index ["account_id"], name: "index_stock_levels_on_account_id"
    t.index ["location_id"], name: "index_stock_levels_on_location_id"
    t.index ["product_id", "location_id"], name: "index_stock_levels_on_product_id_and_location_id", unique: true
    t.index ["product_id"], name: "index_stock_levels_on_product_id"
  end

  create_table "stock_movements", force: :cascade do |t|
    t.integer "product_id", null: false
    t.integer "source_location_id"
    t.integer "destination_location_id"
    t.string "movement_type", null: false
    t.integer "quantity", null: false
    t.integer "reference_id"
    t.string "reference_type"
    t.integer "user_id", null: false
    t.text "notes"
    t.datetime "movement_date", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "account_id"
    t.integer "balance_before"
    t.integer "balance_after"
    t.string "operation_key"
    t.integer "units_per_pack"
    t.decimal "unit_cost", precision: 10, scale: 2
    t.string "cost_currency"
    t.integer "unit_conversion_id"
    t.index ["account_id"], name: "index_stock_movements_on_account_id"
    t.index ["destination_location_id"], name: "index_stock_movements_on_destination_location_id"
    t.index ["operation_key"], name: "index_stock_movements_on_operation_key", unique: true
    t.index ["product_id"], name: "index_stock_movements_on_product_id"
    t.index ["reference_type", "reference_id"], name: "index_stock_movements_on_reference_type_and_reference_id"
    t.index ["source_location_id"], name: "index_stock_movements_on_source_location_id"
    t.index ["unit_conversion_id"], name: "index_stock_movements_on_unit_conversion_id"
    t.index ["user_id"], name: "index_stock_movements_on_user_id"
  end

  create_table "stock_reservations", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "stock_level_id", null: false
    t.integer "user_id", null: false
    t.integer "released_by_id"
    t.datetime "released_at"
    t.integer "quantity", null: false
    t.string "token", null: false
    t.text "reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "expires_at"
    t.string "release_reason"
    t.index ["account_id"], name: "index_stock_reservations_on_account_id"
    t.index ["released_by_id"], name: "index_stock_reservations_on_released_by_id"
    t.index ["stock_level_id", "user_id", "token"], name: "idx_on_stock_level_id_user_id_token_4b0a2754ba", unique: true
    t.index ["stock_level_id"], name: "index_stock_reservations_on_stock_level_id"
    t.index ["user_id"], name: "index_stock_reservations_on_user_id"
    t.check_constraint "quantity > 0", name: "positive_reserved_units"
  end

  create_table "store_sales", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "user_id", null: false
    t.integer "location_id", null: false
    t.integer "merchant_customer_id"
    t.string "customer_name"
    t.string "reference", null: false
    t.string "submission_token", null: false
    t.string "request_fingerprint", null: false
    t.string "currency", null: false
    t.decimal "total_amount", precision: 14, scale: 2, null: false
    t.datetime "transaction_date", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id", "submission_token"], name: "index_store_sales_on_account_id_and_submission_token", unique: true
    t.index ["account_id"], name: "index_store_sales_on_account_id"
    t.index ["location_id"], name: "index_store_sales_on_location_id"
    t.index ["merchant_customer_id"], name: "index_store_sales_on_merchant_customer_id"
    t.index ["reference"], name: "index_store_sales_on_reference", unique: true
    t.index ["user_id"], name: "index_store_sales_on_user_id"
    t.check_constraint "total_amount >= 0 AND total_amount < 100000000", name: "store_sale_total_valid"
    t.index ["id", "account_id", "location_id", "user_id"], name: "idx_inventory_sale_identity", unique: true
  end

  create_table "supplier_products", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "supplier_id", null: false
    t.integer "product_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_supplier_products_on_account_id"
    t.index ["product_id"], name: "index_supplier_products_on_product_id"
    t.index ["supplier_id", "product_id"], name: "index_supplier_products_on_supplier_id_and_product_id", unique: true
    t.index ["supplier_id"], name: "index_supplier_products_on_supplier_id"
  end

  create_table "supplier_users", force: :cascade do |t|
    t.integer "supplier_id", null: false
    t.integer "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["supplier_id", "user_id"], name: "index_supplier_users_on_supplier_id_and_user_id", unique: true
    t.index ["supplier_id"], name: "index_supplier_users_on_supplier_id"
    t.index ["user_id"], name: "index_supplier_users_on_user_id"
  end

  create_table "suppliers", force: :cascade do |t|
    t.string "name", null: false
    t.string "contact_email"
    t.string "contact_phone"
    t.text "address"
    t.integer "default_lead_time_days", default: 7
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "shop_slug"
    t.string "shop_status", default: "draft", null: false
    t.text "shop_description"
    t.string "shop_image_url"
    t.text "search_tags"
    t.datetime "discarded_at"
    t.integer "owner_account_id"
    t.string "contact_person"
    t.text "supplied_categories"
    t.text "notes"
    t.datetime "contact_archived_at"
    t.integer "lock_version", default: 0, null: false
    t.index ["discarded_at"], name: "index_suppliers_on_discarded_at"
    t.index ["owner_account_id"], name: "index_suppliers_on_owner_account_id"
    t.index ["shop_slug"], name: "index_suppliers_on_shop_slug", unique: true
    t.index ["shop_status"], name: "index_suppliers_on_shop_status"
  end

  create_table "taggings", force: :cascade do |t|
    t.integer "tag_id", null: false
    t.string "taggable_type", null: false
    t.integer "taggable_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["tag_id", "taggable_type", "taggable_id"], name: "index_taggings_on_tag_id_and_taggable_type_and_taggable_id", unique: true
    t.index ["tag_id"], name: "index_taggings_on_tag_id"
    t.index ["taggable_type", "taggable_id"], name: "index_taggings_on_taggable"
  end

  create_table "tags", force: :cascade do |t|
    t.string "name", null: false
    t.string "slug", null: false
    t.string "context", default: "category", null: false
    t.string "display_name"
    t.text "description"
    t.boolean "marketplace_section", default: true, null: false
    t.integer "position", default: 100, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["context", "slug"], name: "index_tags_on_context_and_slug", unique: true
    t.index ["marketplace_section", "position"], name: "index_tags_on_marketplace_section_and_position"
  end

  create_table "tenant_accesses", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "tenant_id", null: false
    t.integer "user_id", null: false
    t.boolean "active", default: false, null: false
    t.datetime "invited_at"
    t.datetime "activated_at"
    t.boolean "requires_existing_password", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_tenant_accesses_on_account_id"
    t.index ["tenant_id", "user_id"], name: "index_active_tenant_identity", unique: true, where: "active = TRUE"
    t.index ["tenant_id"], name: "index_tenant_accesses_on_tenant_id"
    t.index ["user_id"], name: "index_tenant_accesses_on_user_id"
  end

  create_table "tenants", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "property_id", null: false
    t.string "name", null: false
    t.string "phone"
    t.string "email"
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "lock_version", default: 0, null: false
    t.string "first_name"
    t.string "last_name"
    t.string "emergency_contact"
    t.date "move_in_date"
    t.date "move_out_date"
    t.string "status", default: "active", null: false
    t.text "notes"
    t.integer "property_unit_id"
    t.index ["account_id"], name: "index_tenants_on_account_id"
    t.index ["id", "account_id"], name: "index_tenants_on_id_and_account_id", unique: true
    t.index ["property_id"], name: "index_tenants_on_property_id"
    t.index ["property_unit_id"], name: "index_tenants_on_property_unit_id"
  end

  create_table "treatment_activities", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "patient_id", null: false
    t.integer "treatment_plan_id", null: false
    t.integer "medication_record_id"
    t.integer "appointment_id"
    t.integer "assignee_id"
    t.string "activity_type", null: false
    t.text "description", null: false
    t.date "due_date"
    t.string "status", default: "pending", null: false
    t.text "patient_instructions"
    t.text "outcome_notes"
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_treatment_activities_on_account_id"
    t.index ["appointment_id"], name: "index_treatment_activities_on_appointment_id"
    t.index ["assignee_id"], name: "index_treatment_activities_on_assignee_id"
    t.index ["medication_record_id"], name: "index_treatment_activities_on_medication_record_id"
    t.index ["patient_id"], name: "index_treatment_activities_on_patient_id"
    t.index ["treatment_plan_id"], name: "index_treatment_activities_on_treatment_plan_id"
  end

  create_table "treatment_feedbacks", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "patient_id", null: false
    t.integer "treatment_plan_id", null: false
    t.integer "author_id", null: false
    t.text "body", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_treatment_feedbacks_on_account_id"
    t.index ["author_id"], name: "index_treatment_feedbacks_on_author_id"
    t.index ["patient_id"], name: "index_treatment_feedbacks_on_patient_id"
    t.index ["treatment_plan_id"], name: "index_treatment_feedbacks_on_treatment_plan_id"
  end

  create_table "treatment_goals", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "patient_id", null: false
    t.integer "treatment_plan_id", null: false
    t.integer "baseline_observation_id"
    t.text "description", null: false
    t.string "measurement_type"
    t.decimal "baseline_value", precision: 24, scale: 8
    t.decimal "target_value", precision: 24, scale: 8
    t.decimal "target_minimum", precision: 24, scale: 8
    t.decimal "target_maximum", precision: 24, scale: 8
    t.string "unit"
    t.string "direction", default: "qualitative", null: false
    t.date "start_date", null: false
    t.date "target_date"
    t.string "status", default: "active", null: false
    t.text "review_notes"
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_treatment_goals_on_account_id"
    t.index ["baseline_observation_id"], name: "index_treatment_goals_on_baseline_observation_id"
    t.index ["patient_id"], name: "index_treatment_goals_on_patient_id"
    t.index ["treatment_plan_id"], name: "index_treatment_goals_on_treatment_plan_id"
  end

  create_table "treatment_plans", force: :cascade do |t|
    t.integer "account_id", null: false
    t.integer "patient_id", null: false
    t.integer "consultation_id"
    t.integer "author_id", null: false
    t.integer "physician_id", null: false
    t.string "title", null: false
    t.string "documented_condition"
    t.text "description"
    t.date "start_date", null: false
    t.date "review_date"
    t.date "end_date"
    t.string "status", default: "draft", null: false
    t.text "clinical_notes"
    t.text "patient_instructions"
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_treatment_plans_on_account_id"
    t.index ["author_id"], name: "index_treatment_plans_on_author_id"
    t.index ["consultation_id"], name: "index_treatment_plans_on_consultation_id"
    t.index ["id", "patient_id", "account_id"], name: "index_plan_patient_owner", unique: true
    t.index ["patient_id"], name: "index_treatment_plans_on_patient_id"
    t.index ["physician_id"], name: "index_treatment_plans_on_physician_id"
  end

  create_table "unit_conversions", force: :cascade do |t|
    t.integer "product_id", null: false
    t.string "name", null: false
    t.string "base_unit", null: false
    t.integer "multiplier", null: false
    t.date "effective_on", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_id", "name", "effective_on"], name: "index_unit_conversions_on_product_id_and_name_and_effective_on", unique: true
    t.index ["product_id"], name: "index_unit_conversions_on_product_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", null: false
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.string "role", null: false
    t.integer "location_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "password_digest"
    t.integer "patient_session_version", default: 0, null: false
    t.integer "property_session_version", default: 0, null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["location_id"], name: "index_users_on_location_id"
  end

  create_table "webhook_events", force: :cascade do |t|
    t.string "provider", null: false
    t.string "external_id", null: false
    t.string "event_type", null: false
    t.text "payload", null: false
    t.string "status", default: "received", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider", "external_id"], name: "index_webhook_events_on_provider_and_external_id", unique: true
  end

  add_foreign_key "account_memberships", "accounts"
  add_foreign_key "account_memberships", "users"
  add_foreign_key "accounts", "users", column: "created_by_id"
  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "appointments", "accounts"
  add_foreign_key "appointments", "appointments", column: "follow_up_of_id"
  add_foreign_key "appointments", "patients"
  add_foreign_key "appointments", "patients", column: ["patient_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "appointments", "users", column: "physician_id"
  add_foreign_key "appointments", "users", column: "requested_by_id"
  add_foreign_key "audit_logs", "users", column: "actor_id"
  add_foreign_key "availability_slots", "suppliers"
  add_foreign_key "business_expense_revisions", "business_expenses"
  add_foreign_key "business_expense_revisions", "users"
  add_foreign_key "business_expenses", "accounts"
  add_foreign_key "business_expenses", "suppliers"
  add_foreign_key "business_expenses", "users"
  add_foreign_key "cart_items", "carts"
  add_foreign_key "cart_items", "products"
  add_foreign_key "carts", "accounts", column: "customer_account_id"
  add_foreign_key "carts", "users"
  add_foreign_key "clinic_memberships", "accounts"
  add_foreign_key "clinic_memberships", "users"
  add_foreign_key "clinic_services", "accounts"
  add_foreign_key "clinical_measurement_settings", "accounts"
  add_foreign_key "clinical_releases", "accounts"
  add_foreign_key "clinical_releases", "patients"
  add_foreign_key "clinical_releases", "patients", column: ["patient_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "clinical_releases", "users", column: "actor_id"
  add_foreign_key "clinical_revisions", "accounts"
  add_foreign_key "clinical_revisions", "patients"
  add_foreign_key "clinical_revisions", "patients", column: ["patient_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "clinical_revisions", "users", column: "actor_id"
  add_foreign_key "consultations", "accounts"
  add_foreign_key "consultations", "appointments"
  add_foreign_key "consultations", "appointments", column: ["appointment_id", "patient_id", "account_id"], primary_key: ["id", "patient_id", "account_id"]
  add_foreign_key "consultations", "consultations", column: "previous_id"
  add_foreign_key "consultations", "consultations", column: ["previous_id", "patient_id", "account_id"], primary_key: ["id", "patient_id", "account_id"]
  add_foreign_key "consultations", "patients"
  add_foreign_key "consultations", "patients", column: ["patient_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "consultations", "users", column: "author_id"
  add_foreign_key "conversations", "accounts"
  add_foreign_key "conversations", "orders"
  add_foreign_key "conversations", "service_bookings"
  add_foreign_key "conversations", "suppliers"
  add_foreign_key "conversations", "users", column: "customer_id"
  add_foreign_key "customer_profiles", "accounts"
  add_foreign_key "customer_profiles", "users"
  add_foreign_key "demand_forecasts", "locations"
  add_foreign_key "demand_forecasts", "products"
  add_foreign_key "inventory_sale_payments", "accounts"
  add_foreign_key "inventory_sale_payments", "inventory_till_sessions"
  add_foreign_key "inventory_sale_payments", "inventory_till_sessions", column: ["inventory_till_session_id", "account_id", "location_id", "user_id"], primary_key: ["id", "account_id", "location_id", "user_id"]
  add_foreign_key "inventory_sale_payments", "locations"
  add_foreign_key "inventory_sale_payments", "store_sales"
  add_foreign_key "inventory_sale_payments", "store_sales", column: ["store_sale_id", "account_id", "location_id", "user_id"], primary_key: ["id", "account_id", "location_id", "user_id"]
  add_foreign_key "inventory_sale_payments", "users"
  add_foreign_key "inventory_till_counts", "accounts"
  add_foreign_key "inventory_till_counts", "inventory_till_sessions"
  add_foreign_key "inventory_till_counts", "inventory_till_sessions", column: ["inventory_till_session_id", "account_id", "location_id", "user_id"], primary_key: ["id", "account_id", "location_id", "user_id"]
  add_foreign_key "inventory_till_counts", "locations"
  add_foreign_key "inventory_till_counts", "users"
  add_foreign_key "inventory_till_sessions", "accounts"
  add_foreign_key "inventory_till_sessions", "locations"
  add_foreign_key "inventory_till_sessions", "users"
  add_foreign_key "locations", "accounts"
  add_foreign_key "locations", "users", column: "manager_id"
  add_foreign_key "maintenance_messages", "accounts"
  add_foreign_key "maintenance_messages", "maintenance_requests"
  add_foreign_key "maintenance_messages", "users", column: "author_id"
  add_foreign_key "maintenance_requests", "accounts"
  add_foreign_key "maintenance_requests", "properties"
  add_foreign_key "maintenance_requests", "properties", column: ["property_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "maintenance_requests", "property_units", column: ["property_unit_id", "property_id", "account_id"], primary_key: ["id", "property_id", "account_id"]
  add_foreign_key "maintenance_requests", "tenants"
  add_foreign_key "maintenance_requests", "tenants", column: ["tenant_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "maintenance_requests", "users", column: "reporter_id"
  add_foreign_key "maintenance_requests", "users", column: "responsible_user_id"
  add_foreign_key "marketplace_listings", "accounts"
  add_foreign_key "marketplace_listings", "products"
  add_foreign_key "marketplace_listings", "service_listings"
  add_foreign_key "medication_records", "accounts"
  add_foreign_key "medication_records", "consultations"
  add_foreign_key "medication_records", "patients"
  add_foreign_key "medication_records", "patients", column: ["patient_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "medication_records", "treatment_plans"
  add_foreign_key "medication_records", "treatment_plans", column: ["treatment_plan_id", "patient_id", "account_id"], primary_key: ["id", "patient_id", "account_id"]
  add_foreign_key "medication_records", "users", column: "prescriber_id"
  add_foreign_key "medication_records", "users", column: "recorder_id"
  add_foreign_key "merchant_customers", "accounts"
  add_foreign_key "merchant_customers", "users", column: "platform_user_id"
  add_foreign_key "merchant_profiles", "accounts"
  add_foreign_key "merchant_profiles", "suppliers"
  add_foreign_key "messages", "conversations"
  add_foreign_key "messages", "users", column: "sender_id"
  add_foreign_key "moderation_actions", "users", column: "actor_id"
  add_foreign_key "notifications", "accounts"
  add_foreign_key "notifications", "users"
  add_foreign_key "observation_reviews", "accounts"
  add_foreign_key "observation_reviews", "patient_observations"
  add_foreign_key "observation_reviews", "patient_observations", column: ["patient_observation_id", "patient_id", "account_id"], primary_key: ["id", "patient_id", "account_id"]
  add_foreign_key "observation_reviews", "patients"
  add_foreign_key "observation_reviews", "users", column: "reviewer_id"
  add_foreign_key "order_items", "accounts"
  add_foreign_key "order_items", "orders"
  add_foreign_key "order_items", "products"
  add_foreign_key "order_items", "suppliers"
  add_foreign_key "orders", "accounts", column: "customer_account_id"
  add_foreign_key "orders", "users"
  add_foreign_key "patient_accesses", "accounts"
  add_foreign_key "patient_accesses", "patients"
  add_foreign_key "patient_accesses", "patients", column: ["patient_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "patient_accesses", "users"
  add_foreign_key "patient_financial_entries", "accounts"
  add_foreign_key "patient_financial_entries", "patient_financial_entries", column: "reversal_of_id"
  add_foreign_key "patient_financial_entries", "patient_invoices"
  add_foreign_key "patient_financial_entries", "patient_invoices", column: ["patient_invoice_id", "patient_id", "account_id"], primary_key: ["id", "patient_id", "account_id"]
  add_foreign_key "patient_financial_entries", "patients"
  add_foreign_key "patient_financial_entries", "users", column: "recorder_id"
  add_foreign_key "patient_intakes", "accounts"
  add_foreign_key "patient_intakes", "appointments"
  add_foreign_key "patient_intakes", "appointments", column: ["appointment_id", "patient_id", "account_id"], primary_key: ["id", "patient_id", "account_id"]
  add_foreign_key "patient_intakes", "patients"
  add_foreign_key "patient_intakes", "patients", column: ["patient_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "patient_intakes", "users", column: "recorder_id"
  add_foreign_key "patient_invoice_lines", "clinic_services"
  add_foreign_key "patient_invoice_lines", "patient_invoices"
  add_foreign_key "patient_invoices", "accounts"
  add_foreign_key "patient_invoices", "appointments"
  add_foreign_key "patient_invoices", "consultations"
  add_foreign_key "patient_invoices", "patients"
  add_foreign_key "patient_invoices", "patients", column: ["patient_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "patient_invoices", "users", column: "recorder_id"
  add_foreign_key "patient_observations", "accounts"
  add_foreign_key "patient_observations", "appointments"
  add_foreign_key "patient_observations", "appointments", column: ["appointment_id", "patient_id", "account_id"], primary_key: ["id", "patient_id", "account_id"]
  add_foreign_key "patient_observations", "consultations"
  add_foreign_key "patient_observations", "consultations", column: ["consultation_id", "patient_id", "account_id"], primary_key: ["id", "patient_id", "account_id"]
  add_foreign_key "patient_observations", "medication_records"
  add_foreign_key "patient_observations", "patient_observations", column: "previous_id"
  add_foreign_key "patient_observations", "patient_observations", column: ["previous_id", "patient_id", "account_id"], primary_key: ["id", "patient_id", "account_id"]
  add_foreign_key "patient_observations", "patients"
  add_foreign_key "patient_observations", "patients", column: ["patient_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "patient_observations", "users", column: "recorder_id"
  add_foreign_key "patients", "accounts"
  add_foreign_key "payments", "orders"
  add_foreign_key "products", "accounts"
  add_foreign_key "products", "categories"
  add_foreign_key "products", "suppliers"
  add_foreign_key "properties", "accounts"
  add_foreign_key "property_conditions", "accounts"
  add_foreign_key "property_conditions", "properties"
  add_foreign_key "property_conditions", "properties", column: ["property_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "property_conditions", "property_conditions", column: "previous_id"
  add_foreign_key "property_conditions", "property_conditions", column: ["previous_id", "property_id", "account_id"], primary_key: ["id", "property_id", "account_id"]
  add_foreign_key "property_conditions", "property_leases"
  add_foreign_key "property_conditions", "property_leases", column: ["property_lease_id", "property_id", "account_id"], primary_key: ["id", "property_id", "account_id"]
  add_foreign_key "property_conditions", "property_units", column: ["property_unit_id", "property_id", "account_id"], primary_key: ["id", "property_id", "account_id"]
  add_foreign_key "property_conditions", "tenants"
  add_foreign_key "property_conditions", "tenants", column: ["tenant_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "property_conditions", "users", column: "reporter_id"
  add_foreign_key "property_documents", "accounts"
  add_foreign_key "property_documents", "users", column: "uploader_id"
  add_foreign_key "property_lease_tenants", "accounts"
  add_foreign_key "property_lease_tenants", "property_leases"
  add_foreign_key "property_lease_tenants", "tenants"
  add_foreign_key "property_lease_tenants", "tenants", column: ["tenant_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "property_leases", "accounts"
  add_foreign_key "property_leases", "properties"
  add_foreign_key "property_leases", "properties", column: ["property_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "property_leases", "property_leases", column: "previous_id"
  add_foreign_key "property_leases", "property_units", column: ["property_unit_id", "property_id", "account_id"], primary_key: ["id", "property_id", "account_id"]
  add_foreign_key "property_memberships", "accounts"
  add_foreign_key "property_memberships", "users"
  add_foreign_key "property_payment_events", "accounts"
  add_foreign_key "property_payment_events", "properties"
  add_foreign_key "property_payment_events", "rent_entries"
  add_foreign_key "property_payment_events", "rent_entries", column: ["rent_entry_id", "tenant_id", "account_id", "property_id"], primary_key: ["id", "tenant_id", "account_id", "property_id"]
  add_foreign_key "property_payment_events", "tenants"
  add_foreign_key "property_payment_events", "users", column: "recorder_id"
  add_foreign_key "property_units", "accounts"
  add_foreign_key "property_units", "properties", column: ["property_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "purchase_order_items", "products"
  add_foreign_key "purchase_order_items", "purchase_orders"
  add_foreign_key "purchase_orders", "accounts"
  add_foreign_key "purchase_orders", "locations", column: "received_location_id"
  add_foreign_key "purchase_orders", "locations", column: "receiving_location_id"
  add_foreign_key "purchase_orders", "suppliers"
  add_foreign_key "purchase_orders", "users"
  add_foreign_key "purchase_receipt_lines", "purchase_order_items"
  add_foreign_key "purchase_receipt_lines", "purchase_receipts"
  add_foreign_key "purchase_receipts", "accounts"
  add_foreign_key "purchase_receipts", "locations"
  add_foreign_key "purchase_receipts", "purchase_orders"
  add_foreign_key "purchase_receipts", "users"
  add_foreign_key "rent_entries", "accounts"
  add_foreign_key "rent_entries", "properties"
  add_foreign_key "rent_entries", "properties", column: ["property_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "rent_entries", "property_leases"
  add_foreign_key "rent_entries", "property_leases", column: ["property_lease_id", "property_id", "account_id"], primary_key: ["id", "property_id", "account_id"]
  add_foreign_key "rent_entries", "property_units", column: ["property_unit_id", "property_id", "account_id"], primary_key: ["id", "property_id", "account_id"]
  add_foreign_key "rent_entries", "tenants"
  add_foreign_key "rent_entries", "tenants", column: ["tenant_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "reports", "accounts"
  add_foreign_key "reports", "users", column: "reporter_id"
  add_foreign_key "reviews", "accounts"
  add_foreign_key "reviews", "order_items"
  add_foreign_key "reviews", "products"
  add_foreign_key "reviews", "service_listings"
  add_foreign_key "reviews", "suppliers"
  add_foreign_key "reviews", "users"
  add_foreign_key "sales_transactions", "locations"
  add_foreign_key "sales_transactions", "products"
  add_foreign_key "sales_transactions", "store_sales"
  add_foreign_key "sales_transactions", "users"
  add_foreign_key "service_booking_items", "service_bookings"
  add_foreign_key "service_booking_items", "service_listings"
  add_foreign_key "service_bookings", "accounts"
  add_foreign_key "service_bookings", "suppliers"
  add_foreign_key "service_bookings", "users"
  add_foreign_key "service_listings", "accounts"
  add_foreign_key "service_listings", "suppliers"
  add_foreign_key "stock_count_lines", "stock_counts"
  add_foreign_key "stock_count_lines", "stock_levels"
  add_foreign_key "stock_count_lines", "stock_movements"
  add_foreign_key "stock_counts", "accounts"
  add_foreign_key "stock_counts", "locations"
  add_foreign_key "stock_counts", "users"
  add_foreign_key "stock_counts", "users", column: "posted_by_id"
  add_foreign_key "stock_levels", "accounts"
  add_foreign_key "stock_levels", "locations"
  add_foreign_key "stock_levels", "products"
  add_foreign_key "stock_movements", "accounts"
  add_foreign_key "stock_movements", "locations", column: "destination_location_id"
  add_foreign_key "stock_movements", "locations", column: "source_location_id"
  add_foreign_key "stock_movements", "products"
  add_foreign_key "stock_movements", "unit_conversions"
  add_foreign_key "stock_movements", "users"
  add_foreign_key "stock_reservations", "accounts"
  add_foreign_key "stock_reservations", "stock_levels"
  add_foreign_key "stock_reservations", "users"
  add_foreign_key "stock_reservations", "users", column: "released_by_id"
  add_foreign_key "store_sales", "accounts"
  add_foreign_key "store_sales", "locations"
  add_foreign_key "store_sales", "merchant_customers"
  add_foreign_key "store_sales", "users"
  add_foreign_key "supplier_products", "accounts"
  add_foreign_key "supplier_products", "products"
  add_foreign_key "supplier_products", "suppliers"
  add_foreign_key "supplier_users", "suppliers"
  add_foreign_key "supplier_users", "users"
  add_foreign_key "suppliers", "accounts", column: "owner_account_id"
  add_foreign_key "taggings", "tags"
  add_foreign_key "tenant_accesses", "accounts"
  add_foreign_key "tenant_accesses", "tenants"
  add_foreign_key "tenant_accesses", "tenants", column: ["tenant_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "tenant_accesses", "users"
  add_foreign_key "tenants", "accounts"
  add_foreign_key "tenants", "properties"
  add_foreign_key "tenants", "properties", column: ["property_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "tenants", "property_units", column: ["property_unit_id", "property_id", "account_id"], primary_key: ["id", "property_id", "account_id"]
  add_foreign_key "treatment_activities", "accounts"
  add_foreign_key "treatment_activities", "appointments"
  add_foreign_key "treatment_activities", "medication_records"
  add_foreign_key "treatment_activities", "patients"
  add_foreign_key "treatment_activities", "patients", column: ["patient_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "treatment_activities", "treatment_plans"
  add_foreign_key "treatment_activities", "treatment_plans", column: ["treatment_plan_id", "patient_id", "account_id"], primary_key: ["id", "patient_id", "account_id"]
  add_foreign_key "treatment_activities", "users", column: "assignee_id"
  add_foreign_key "treatment_feedbacks", "accounts"
  add_foreign_key "treatment_feedbacks", "patients"
  add_foreign_key "treatment_feedbacks", "patients", column: ["patient_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "treatment_feedbacks", "treatment_plans"
  add_foreign_key "treatment_feedbacks", "treatment_plans", column: ["treatment_plan_id", "patient_id", "account_id"], primary_key: ["id", "patient_id", "account_id"]
  add_foreign_key "treatment_feedbacks", "users", column: "author_id"
  add_foreign_key "treatment_goals", "accounts"
  add_foreign_key "treatment_goals", "patient_observations", column: "baseline_observation_id"
  add_foreign_key "treatment_goals", "patients"
  add_foreign_key "treatment_goals", "patients", column: ["patient_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "treatment_goals", "treatment_plans"
  add_foreign_key "treatment_goals", "treatment_plans", column: ["treatment_plan_id", "patient_id", "account_id"], primary_key: ["id", "patient_id", "account_id"]
  add_foreign_key "treatment_plans", "accounts"
  add_foreign_key "treatment_plans", "consultations"
  add_foreign_key "treatment_plans", "patients"
  add_foreign_key "treatment_plans", "patients", column: ["patient_id", "account_id"], primary_key: ["id", "account_id"]
  add_foreign_key "treatment_plans", "users", column: "author_id"
  add_foreign_key "treatment_plans", "users", column: "physician_id"
  add_foreign_key "unit_conversions", "products"
  add_foreign_key "users", "locations"
end

require Rails.root.join("lib/clinic_history_protection").to_s
ClinicHistoryProtection.install(ActiveRecord::Base.connection)

require Rails.root.join("lib/merchant_history_protection").to_s
MerchantHistoryProtection.install(ActiveRecord::Base.connection)
require Rails.root.join("lib/property_unit_protection").to_s
PropertyUnitProtection.install(ActiveRecord::Base.connection)

require Rails.root.join("lib/property_history_protection").to_s
PropertyHistoryProtection.install(ActiveRecord::Base.connection)

require Rails.root.join("lib/inventory_till_history_protection").to_s
InventoryTillHistoryProtection.install(ActiveRecord::Base.connection)
