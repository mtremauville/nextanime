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

ActiveRecord::Schema[8.1].define(version: 2026_12_01_213551) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "anime_studios", force: :cascade do |t|
    t.bigint "title_id", null: false
    t.bigint "studio_id", null: false
    t.boolean "main", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["studio_id"], name: "index_anime_studios_on_studio_id"
    t.index ["title_id", "studio_id"], name: "index_anime_studios_on_title_id_and_studio_id", unique: true
    t.index ["title_id"], name: "index_anime_studios_on_anime_id_where_main", unique: true, where: "main"
  end

  create_table "anime_tags", force: :cascade do |t|
    t.bigint "title_id", null: false
    t.bigint "tag_id", null: false
    t.integer "rank", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["tag_id"], name: "index_anime_tags_on_tag_id"
    t.index ["title_id", "tag_id"], name: "index_anime_tags_on_title_id_and_tag_id", unique: true
  end

  create_table "genres", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "tmdb_genre_id"
    t.index ["name"], name: "index_genres_on_name", unique: true
    t.index ["tmdb_genre_id"], name: "index_genres_on_tmdb_genre_id", unique: true
  end

  create_table "keywords", force: :cascade do |t|
    t.integer "tmdb_keyword_id", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["tmdb_keyword_id"], name: "index_keywords_on_tmdb_keyword_id", unique: true
  end

  create_table "recommendations", force: :cascade do |t|
    t.bigint "taste_profile_id", null: false
    t.bigint "title_id", null: false
    t.decimal "score", precision: 5, scale: 4, null: false
    t.text "explanation"
    t.string "explanation_digest"
    t.datetime "explained_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["taste_profile_id", "score"], name: "index_recommendations_on_taste_profile_id_and_score"
    t.index ["taste_profile_id", "title_id"], name: "index_recommendations_on_taste_profile_id_and_title_id", unique: true
    t.index ["title_id"], name: "index_recommendations_on_title_id"
  end

  create_table "streaming_availabilities", force: :cascade do |t|
    t.bigint "title_id", null: false
    t.bigint "streaming_platform_id", null: false
    t.string "country_code", null: false
    t.string "offer_type", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["streaming_platform_id", "country_code"], name: "index_streaming_availabilities_on_platform_and_country"
    t.index ["title_id", "streaming_platform_id", "country_code", "offer_type"], name: "index_streaming_availabilities_uniqueness", unique: true
    t.index ["title_id"], name: "index_streaming_availabilities_on_title_id"
  end

  create_table "streaming_links", force: :cascade do |t|
    t.bigint "title_id", null: false
    t.bigint "streaming_platform_id", null: false
    t.string "url", null: false
    t.string "language"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["streaming_platform_id"], name: "index_streaming_links_on_streaming_platform_id"
    t.index ["title_id", "url"], name: "index_streaming_links_on_title_id_and_url", unique: true
    t.index ["title_id"], name: "index_streaming_links_on_title_id"
  end

  create_table "streaming_platforms", force: :cascade do |t|
    t.string "name", null: false
    t.string "slug", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "tmdb_provider_id"
    t.string "logo_path"
    t.index ["name"], name: "index_streaming_platforms_on_name", unique: true
    t.index ["slug"], name: "index_streaming_platforms_on_slug", unique: true
    t.index ["tmdb_provider_id"], name: "index_streaming_platforms_on_tmdb_provider_id", unique: true
  end

  create_table "studios", force: :cascade do |t|
    t.integer "anilist_studio_id", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["anilist_studio_id"], name: "index_studios_on_anilist_studio_id", unique: true
    t.index ["name"], name: "index_studios_on_name", unique: true
  end

  create_table "swipes", force: :cascade do |t|
    t.bigint "taste_profile_id", null: false
    t.bigint "title_id", null: false
    t.boolean "liked", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["taste_profile_id", "title_id"], name: "index_swipes_on_taste_profile_id_and_title_id", unique: true
    t.index ["title_id"], name: "index_swipes_on_title_id"
  end

  create_table "tags", force: :cascade do |t|
    t.integer "anilist_tag_id", null: false
    t.string "name", null: false
    t.string "category"
    t.boolean "adult", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["anilist_tag_id"], name: "index_tags_on_anilist_tag_id", unique: true
  end

  create_table "taste_profiles", force: :cascade do |t|
    t.bigint "user_id"
    t.string "session_token"
    t.jsonb "genre_weights", default: {}, null: false
    t.jsonb "keyword_weights", default: {}, null: false
    t.string "digest"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["session_token"], name: "index_taste_profiles_on_session_token", unique: true, where: "(session_token IS NOT NULL)"
    t.index ["user_id"], name: "index_taste_profiles_on_user_id", unique: true, where: "(user_id IS NOT NULL)"
  end

  create_table "title_genres", force: :cascade do |t|
    t.bigint "title_id", null: false
    t.bigint "genre_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["genre_id"], name: "index_title_genres_on_genre_id"
    t.index ["title_id", "genre_id"], name: "index_title_genres_on_title_id_and_genre_id", unique: true
  end

  create_table "title_keywords", force: :cascade do |t|
    t.bigint "title_id", null: false
    t.bigint "keyword_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["keyword_id"], name: "index_title_keywords_on_keyword_id"
    t.index ["title_id", "keyword_id"], name: "index_title_keywords_on_title_id_and_keyword_id", unique: true
    t.index ["title_id"], name: "index_title_keywords_on_title_id"
  end

  create_table "titles", force: :cascade do |t|
    t.integer "anilist_id"
    t.string "title_romaji"
    t.string "title_english"
    t.string "title_native"
    t.text "description"
    t.string "cover_image_url"
    t.string "banner_image_url"
    t.string "format"
    t.string "airing_status"
    t.string "season"
    t.integer "season_year"
    t.integer "episodes"
    t.integer "duration"
    t.integer "average_score"
    t.float "popularity"
    t.date "start_date"
    t.date "end_date"
    t.integer "next_episode"
    t.datetime "next_airing_at"
    t.datetime "synced_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "kind"
    t.integer "tmdb_id"
    t.string "title"
    t.string "original_title"
    t.text "overview"
    t.string "poster_path"
    t.string "backdrop_path"
    t.date "release_date"
    t.string "original_language"
    t.float "vote_average"
    t.integer "vote_count"
    t.jsonb "watch_links", default: {}, null: false
    t.datetime "enriched_at"
    t.index ["anilist_id"], name: "index_titles_on_anilist_id", unique: true
    t.index ["kind", "tmdb_id"], name: "index_titles_on_kind_and_tmdb_id", unique: true
    t.check_constraint "(tmdb_id IS NULL) = (kind IS NULL)", name: "titles_tmdb_id_and_kind_together"
    t.check_constraint "anilist_id IS NOT NULL OR tmdb_id IS NOT NULL", name: "titles_have_a_source_id"
  end

  create_table "tmdb_matches", force: :cascade do |t|
    t.bigint "title_id", null: false
    t.integer "tmdb_id"
    t.string "media_type"
    t.datetime "checked_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "watch_links", default: {}, null: false
    t.index ["title_id"], name: "index_tmdb_matches_on_title_id", unique: true
    t.check_constraint "(tmdb_id IS NULL) = (media_type IS NULL)", name: "tmdb_matches_id_and_media_type_together"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.integer "failed_attempts", default: 0, null: false
    t.string "unlock_token"
    t.datetime "locked_at"
    t.string "username"
    t.string "country", default: "FR"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["unlock_token"], name: "index_users_on_unlock_token", unique: true
  end

  create_table "watchlist_entries", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "title_id", null: false
    t.integer "status", default: 0, null: false
    t.integer "progress", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["title_id"], name: "index_watchlist_entries_on_title_id"
    t.index ["user_id", "status"], name: "index_watchlist_entries_on_user_id_and_status"
    t.index ["user_id", "title_id"], name: "index_watchlist_entries_on_user_id_and_title_id", unique: true
  end

  add_foreign_key "anime_studios", "studios"
  add_foreign_key "anime_studios", "titles"
  add_foreign_key "anime_tags", "tags"
  add_foreign_key "anime_tags", "titles"
  add_foreign_key "recommendations", "taste_profiles"
  add_foreign_key "recommendations", "titles"
  add_foreign_key "streaming_availabilities", "streaming_platforms"
  add_foreign_key "streaming_availabilities", "titles"
  add_foreign_key "streaming_links", "streaming_platforms"
  add_foreign_key "streaming_links", "titles"
  add_foreign_key "swipes", "taste_profiles"
  add_foreign_key "swipes", "titles"
  add_foreign_key "taste_profiles", "users"
  add_foreign_key "title_genres", "genres"
  add_foreign_key "title_genres", "titles"
  add_foreign_key "title_keywords", "keywords"
  add_foreign_key "title_keywords", "titles"
  add_foreign_key "tmdb_matches", "titles"
  add_foreign_key "watchlist_entries", "titles"
  add_foreign_key "watchlist_entries", "users"
end
