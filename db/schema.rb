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

ActiveRecord::Schema[8.1].define(version: 2026_12_15_214000) do
  create_table "content_categories", force: :cascade do |t|
    t.string "name", null: false
    t.string "slug", null: false
    t.text "description"
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_content_categories_on_name", unique: true
    t.index ["slug"], name: "index_content_categories_on_slug", unique: true
  end

  create_table "content_posts", force: :cascade do |t|
    t.integer "category_id", null: false
    t.string "title", null: false
    t.string "slug", null: false
    t.string "excerpt"
    t.text "body", null: false
    t.string "status", default: "draft", null: false
    t.datetime "published_at"
    t.string "source_title"
    t.string "source_author"
    t.string "source_url"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category_id"], name: "index_content_posts_on_category_id"
    t.index ["slug"], name: "index_content_posts_on_slug", unique: true
    t.index ["status", "published_at"], name: "index_content_posts_on_status_and_published_at"
  end

  create_table "content_taggings", force: :cascade do |t|
    t.integer "post_id", null: false
    t.integer "tag_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["post_id", "tag_id"], name: "index_content_taggings_on_post_id_and_tag_id", unique: true
    t.index ["post_id"], name: "index_content_taggings_on_post_id"
    t.index ["tag_id"], name: "index_content_taggings_on_tag_id"
  end

  create_table "content_tags", force: :cascade do |t|
    t.string "name", null: false
    t.string "slug", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["slug"], name: "index_content_tags_on_slug", unique: true
  end

  create_table "identity_sessions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_identity_sessions_on_user_id"
  end

  create_table "identity_users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email_address"], name: "index_identity_users_on_email_address", unique: true
  end

  create_table "newsletter_subscribers", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "status", default: "pending", null: false
    t.datetime "confirmed_at"
    t.datetime "unsubscribed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "confirmation_sent_at"
    t.index ["email_address"], name: "index_newsletter_subscribers_on_email_address", unique: true
    t.index ["status"], name: "index_newsletter_subscribers_on_status"
  end

  add_foreign_key "content_posts", "content_categories", column: "category_id"
  add_foreign_key "content_taggings", "content_posts", column: "post_id"
  add_foreign_key "content_taggings", "content_tags", column: "tag_id"
  add_foreign_key "identity_sessions", "identity_users", column: "user_id"

  # Virtual tables defined in this database.
  # Note that virtual tables may not work with other database engines. Be careful if changing database.
  create_virtual_table "search_entries", "fts5", ["post_id UNINDEXED", "path UNINDEXED", "published_at UNINDEXED", "title", "excerpt", "body", "tags", "tokenize = 'unicode61 remove_diacritics 2'"]
end
