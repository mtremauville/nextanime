class DropTmdbMatchesAndStreamingLinks < ActiveRecord::Migration[8.1]
  def change
    drop_table :streaming_links do |t|
      t.references :title, null: false, foreign_key: true
      t.references :streaming_platform, null: false, foreign_key: true
      t.string :url, null: false
      t.string :language
      t.timestamps
      t.index [ :title_id, :url ], unique: true
    end

    drop_table :tmdb_matches do |t|
      t.references :title, null: false, foreign_key: true, index: { unique: true }
      t.integer :tmdb_id
      t.string :media_type
      t.datetime :checked_at, null: false
      t.timestamps
      t.jsonb :watch_links, null: false, default: {}
      t.check_constraint "(tmdb_id IS NULL) = (media_type IS NULL)", name: "tmdb_matches_id_and_media_type_together"
    end
  end
end
