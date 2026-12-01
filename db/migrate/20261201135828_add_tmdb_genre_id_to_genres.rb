class AddTmdbGenreIdToGenres < ActiveRecord::Migration[8.1]
  def change
    add_column :genres, :tmdb_genre_id, :integer
    add_index :genres, :tmdb_genre_id, unique: true
  end
end
