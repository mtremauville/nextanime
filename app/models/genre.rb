class Genre < ApplicationRecord
  has_many :title_genres, dependent: :destroy
  has_many :titles, through: :title_genres

  validates :name, presence: true, uniqueness: true

  validates :tmdb_genre_id, uniqueness: true, allow_nil: true

  # The genre of a TMDB id: the one already known by this id, else a legacy genre
  # of the same name that has no TMDB id yet, else a new one.
  def self.from_tmdb(id:, name:)
    genre = find_by(tmdb_genre_id: id) || find_by(name: name, tmdb_genre_id: nil) || new
    genre.update!(tmdb_genre_id: id, name: name)
    genre
  end
end
