# The titles come from TMDB only: the rows that the AniList import left, the rows that depend on
# them and the columns of the AniList data are removed. A rollback gives the columns, the index and
# the constraints back, but not the rows that were deleted.
class DropAnilistColumnsFromTitles < ActiveRecord::Migration[8.1]
  TABLES_OF_TITLES = %i[
    recommendations streaming_availabilities swipes title_genres title_keywords title_releases watchlist_entries
  ].freeze

  ANILIST_COLUMNS = {
    anilist_id: :integer, title_romaji: :string, title_english: :string, title_native: :string,
    description: :text, cover_image_url: :string, banner_image_url: :string,
    format: :string, airing_status: :string, season: :string, season_year: :integer,
    episodes: :integer, duration: :integer, average_score: :integer,
    start_date: :date, end_date: :date, next_episode: :integer, next_airing_at: :datetime
  }.freeze

  def up
    delete_the_rows_of_anilist

    remove_check_constraint :titles, name: "titles_have_a_source_id"
    remove_check_constraint :titles, name: "titles_tmdb_id_and_kind_together"
    remove_index :titles, name: "index_titles_on_anilist_id"
    remove_columns :titles, *ANILIST_COLUMNS.keys

    change_column_null :titles, :title, false
    change_column_null :titles, :kind, false
    change_column_null :titles, :tmdb_id, false
  end

  def down
    change_column_null :titles, :tmdb_id, true
    change_column_null :titles, :kind, true
    change_column_null :titles, :title, true

    ANILIST_COLUMNS.each { |name, type| add_column :titles, name, type }
    add_index :titles, :anilist_id, unique: true, name: "index_titles_on_anilist_id"
    add_check_constraint :titles, "(tmdb_id IS NULL) = (kind IS NULL)", name: "titles_tmdb_id_and_kind_together"
    add_check_constraint :titles, "anilist_id IS NOT NULL OR tmdb_id IS NOT NULL", name: "titles_have_a_source_id"
  end

  private

  def delete_the_rows_of_anilist
    TABLES_OF_TITLES.each do |table|
      execute "DELETE FROM #{table} WHERE title_id IN (SELECT id FROM titles WHERE tmdb_id IS NULL)"
    end
    execute "DELETE FROM titles WHERE tmdb_id IS NULL"
  end
end
