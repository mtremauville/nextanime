class AddTmdbColumnsToTitles < ActiveRecord::Migration[8.1]
  def change
    change_table :titles, bulk: true do |t|
      t.string :kind
      t.integer :tmdb_id
      t.string :title
      t.string :original_title
      t.text :overview
      t.string :poster_path
      t.string :backdrop_path
      t.date :release_date
      t.string :original_language
      t.float :vote_average
      t.integer :vote_count
    end

    change_column_null :titles, :anilist_id, true
    change_column_null :titles, :title_romaji, true

    reversible do |direction|
      direction.up { change_column :titles, :popularity, :float }
      direction.down { change_column :titles, :popularity, :integer, using: "popularity::integer" }
    end

    add_index :titles, %i[kind tmdb_id], unique: true
    add_check_constraint :titles, "(tmdb_id IS NULL) = (kind IS NULL)", name: "titles_tmdb_id_and_kind_together"
    add_check_constraint :titles, "anilist_id IS NOT NULL OR tmdb_id IS NOT NULL", name: "titles_have_a_source_id"
  end
end
