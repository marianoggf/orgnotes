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

ActiveRecord::Schema[8.1].define(version: 2026_12_19_120000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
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
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "assistant_conversations", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "organization_id"
    t.bigint "topic_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "instructions_digest"
    t.bigint "reorganization_id"
    t.index ["organization_id"], name: "index_assistant_conversations_on_organization_id"
    t.index ["reorganization_id"], name: "index_assistant_conversations_on_reorganization_id"
    t.index ["topic_id"], name: "index_assistant_conversations_on_topic_id"
    t.index ["user_id"], name: "index_assistant_conversations_on_user_id"
  end

  create_table "assistant_feedbacks", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "organization_id", null: false
    t.bigint "conversation_id"
    t.string "vote", null: false
    t.text "comment"
    t.jsonb "card"
    t.jsonb "transcript", default: [], null: false
    t.jsonb "instructions", default: {}, null: false
    t.string "revision"
    t.string "issue_url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["conversation_id"], name: "index_assistant_feedbacks_on_conversation_id"
    t.index ["organization_id"], name: "index_assistant_feedbacks_on_organization_id"
    t.index ["user_id"], name: "index_assistant_feedbacks_on_user_id"
  end

  create_table "assistant_messages", force: :cascade do |t|
    t.bigint "conversation_id", null: false
    t.string "role", null: false
    t.jsonb "content", default: [], null: false
    t.text "text"
    t.jsonb "pending_results", default: [], null: false
    t.boolean "dropped", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "api_call"
    t.index ["conversation_id"], name: "index_assistant_messages_on_conversation_id"
  end

  create_table "blocks", force: :cascade do |t|
    t.bigint "topic_id", null: false
    t.string "type", null: false
    t.integer "position", null: false
    t.jsonb "content", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["topic_id", "position"], name: "index_blocks_on_topic_id_and_position"
    t.index ["topic_id"], name: "index_blocks_on_topic_id"
  end

  create_table "feedbacks", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.text "comment", null: false
    t.string "page"
    t.string "revision"
    t.string "issue_url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "topic_id"
    t.index ["topic_id"], name: "index_feedbacks_on_topic_id"
    t.index ["user_id"], name: "index_feedbacks_on_user_id"
  end

  create_table "kinds", force: :cascade do |t|
    t.string "name", limit: 20, null: false
    t.string "color", null: false
    t.string "icon", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "description", default: "", null: false
    t.index ["name"], name: "index_kinds_on_name", unique: true
  end

  create_table "oauth_clients", force: :cascade do |t|
    t.string "uid", null: false
    t.string "secret_digest"
    t.string "name", null: false
    t.string "redirect_uris", default: [], null: false, array: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["uid"], name: "index_oauth_clients_on_uid", unique: true
  end

  create_table "oauth_codes", force: :cascade do |t|
    t.bigint "client_id", null: false
    t.bigint "user_id", null: false
    t.string "digest", null: false
    t.string "redirect_uri", null: false
    t.string "code_challenge", null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["client_id"], name: "index_oauth_codes_on_client_id"
    t.index ["digest"], name: "index_oauth_codes_on_digest", unique: true
    t.index ["user_id"], name: "index_oauth_codes_on_user_id"
  end

  create_table "oauth_tokens", force: :cascade do |t|
    t.bigint "client_id", null: false
    t.bigint "user_id", null: false
    t.string "access_digest", null: false
    t.string "refresh_digest", null: false
    t.datetime "expires_at", null: false
    t.datetime "refresh_expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["access_digest"], name: "index_oauth_tokens_on_access_digest", unique: true
    t.index ["client_id"], name: "index_oauth_tokens_on_client_id"
    t.index ["refresh_digest"], name: "index_oauth_tokens_on_refresh_digest", unique: true
    t.index ["user_id"], name: "index_oauth_tokens_on_user_id"
  end

  create_table "organization_reorganizations", force: :cascade do |t|
    t.bigint "organization_id", null: false
    t.bigint "user_id", null: false
    t.text "summary", default: "", null: false
    t.jsonb "proposed", default: [], null: false
    t.jsonb "accepted", default: [], null: false
    t.jsonb "order_before"
    t.datetime "applied_at"
    t.datetime "undone_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["organization_id"], name: "index_organization_reorganizations_on_organization_id"
    t.index ["user_id"], name: "index_organization_reorganizations_on_user_id"
  end

  create_table "organizations", force: :cascade do |t|
    t.string "slug", null: false
    t.string "name", null: false
    t.string "initials", default: "", null: false
    t.string "tagline", default: "", null: false
    t.text "subtitle", default: "", null: false
    t.string "badge", default: "", null: false
    t.string "industry", default: "", null: false
    t.string "city", default: "", null: false
    t.integer "founded"
    t.integer "employees"
    t.string "stage", default: "", null: false
    t.string "website", default: "", null: false
    t.string "tags", default: [], null: false, array: true
    t.string "cuit", default: "", null: false
    t.string "legal_name", default: "", null: false
    t.string "address", default: "", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "logo_hue", default: 0, null: false
    t.integer "cover_hue", default: 0, null: false
    t.integer "initials_colour"
    t.index ["slug"], name: "index_organizations_on_slug", unique: true
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "last_active_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "unlocked_at"
    t.integer "pin_failures", default: 0, null: false
    t.boolean "developer", default: false, null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "settings", force: :cascade do |t|
    t.boolean "proposals", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "shares", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.text "text", default: "", null: false
    t.jsonb "recommended", default: [], null: false
    t.datetime "recommending_at"
    t.string "error"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_shares_on_user_id"
  end

  create_table "topic_activities", force: :cascade do |t|
    t.bigint "topic_id", null: false
    t.bigint "user_id"
    t.string "action", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["topic_id"], name: "index_topic_activities_on_topic_id"
    t.index ["updated_at"], name: "index_topic_activities_on_updated_at"
    t.index ["user_id"], name: "index_topic_activities_on_user_id"
  end

  create_table "topic_animations", force: :cascade do |t|
    t.bigint "topic_id", null: false
    t.bigint "user_id", null: false
    t.bigint "based_on_id"
    t.text "instructions", default: "", null: false
    t.string "status", default: "working", null: false
    t.jsonb "script"
    t.string "failure"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "seen_at"
    t.index ["based_on_id"], name: "index_topic_animations_on_based_on_id"
    t.index ["topic_id"], name: "index_topic_animations_on_topic_id"
    t.index ["user_id", "created_at"], name: "index_topic_animations_on_user_id_and_created_at"
    t.index ["user_id"], name: "index_topic_animations_on_user_id"
  end

  create_table "topic_versions", force: :cascade do |t|
    t.bigint "topic_id", null: false
    t.string "title", default: "", null: false
    t.jsonb "blocks", default: [], null: false
    t.boolean "undone", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "kind_id"
    t.bigint "user_id"
    t.bigint "reorganization_id"
    t.index ["kind_id"], name: "index_topic_versions_on_kind_id"
    t.index ["reorganization_id"], name: "index_topic_versions_on_reorganization_id"
    t.index ["topic_id"], name: "index_topic_versions_on_topic_id"
    t.index ["user_id"], name: "index_topic_versions_on_user_id"
  end

  create_table "topics", force: :cascade do |t|
    t.bigint "organization_id", null: false
    t.string "title", default: "", null: false
    t.integer "position"
    t.boolean "draft", default: true, null: false
    t.bigint "original_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "kind_id", default: 1, null: false
    t.boolean "published", default: true, null: false
    t.bigint "creator_id"
    t.boolean "proposal", default: false, null: false
    t.datetime "deleted_at"
    t.jsonb "deletion_suggestion"
    t.index ["creator_id"], name: "index_topics_on_creator_id"
    t.index ["kind_id"], name: "index_topics_on_kind_id"
    t.index ["organization_id", "position"], name: "index_topics_on_organization_id_and_position"
    t.index ["organization_id"], name: "index_topics_on_organization_id"
    t.index ["original_id"], name: "index_topics_on_original_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", null: false
    t.string "name", default: "", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "welcome_closed_at"
    t.string "theme", default: "classic", null: false
    t.string "pin_digest"
    t.datetime "news_read_at"
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "assistant_conversations", "organization_reorganizations", column: "reorganization_id"
  add_foreign_key "assistant_conversations", "organizations"
  add_foreign_key "assistant_conversations", "topics"
  add_foreign_key "assistant_conversations", "users"
  add_foreign_key "assistant_feedbacks", "assistant_conversations", column: "conversation_id", on_delete: :nullify
  add_foreign_key "assistant_feedbacks", "organizations"
  add_foreign_key "assistant_feedbacks", "users"
  add_foreign_key "assistant_messages", "assistant_conversations", column: "conversation_id"
  add_foreign_key "blocks", "topics"
  add_foreign_key "feedbacks", "topics", on_delete: :nullify
  add_foreign_key "feedbacks", "users"
  add_foreign_key "oauth_codes", "oauth_clients", column: "client_id"
  add_foreign_key "oauth_codes", "users"
  add_foreign_key "oauth_tokens", "oauth_clients", column: "client_id"
  add_foreign_key "oauth_tokens", "users"
  add_foreign_key "organization_reorganizations", "organizations"
  add_foreign_key "organization_reorganizations", "users"
  add_foreign_key "sessions", "users"
  add_foreign_key "shares", "users"
  add_foreign_key "topic_activities", "topics"
  add_foreign_key "topic_activities", "users"
  add_foreign_key "topic_animations", "topic_animations", column: "based_on_id"
  add_foreign_key "topic_animations", "topics"
  add_foreign_key "topic_animations", "users"
  add_foreign_key "topic_versions", "kinds"
  add_foreign_key "topic_versions", "organization_reorganizations", column: "reorganization_id", on_delete: :nullify
  add_foreign_key "topic_versions", "topics"
  add_foreign_key "topic_versions", "users"
  add_foreign_key "topics", "kinds"
  add_foreign_key "topics", "organizations"
  add_foreign_key "topics", "topics", column: "original_id"
  add_foreign_key "topics", "users", column: "creator_id"
end
