class RenameAnimeToTitle < ActiveRecord::Migration[8.1]
  TABLES_REFERENCING_THE_MODEL = %i[
    title_genres anime_studios anime_tags recommendations streaming_availabilities
    streaming_links swipes tmdb_matches watchlist_entries
  ].freeze

  def change
    rename_table :animes, :titles
    rename_table :anime_genres, :title_genres

    TABLES_REFERENCING_THE_MODEL.each do |table|
      rename_column table, :anime_id, :title_id
    end
  end
end
