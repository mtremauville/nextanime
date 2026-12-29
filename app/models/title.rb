class Title < ApplicationRecord
  enum :kind, { movie: "movie", tv: "tv" }, prefix: true, validate: { allow_nil: true }

  IMAGE_BASE_URL = "https://image.tmdb.org/t/p".freeze
  DEFAULT_POSTER_WIDTH = 342
  DEFAULT_BACKDROP_WIDTH = 1280

  # The titles of TMDB to refresh: never enriched first, then the oldest.
  scope :stale, ->(before) {
    from_tmdb.where(enriched_at: nil).or(from_tmdb.where(enriched_at: ...before))
             .order(arel_table[:enriched_at].asc.nulls_first)
  }
  scope :most_popular, ->(count) { order(arel_table[:popularity].desc.nulls_last).limit(count) }
  scope :awaiting_enrichment, -> { where.not(tmdb_id: nil).where(enriched_at: nil) }
  scope :from_tmdb, -> { where.not(tmdb_id: nil) }

  has_many :title_genres, dependent: :destroy
  has_many :genres, through: :title_genres
  has_many :title_keywords, dependent: :destroy
  has_many :keywords, through: :title_keywords
  has_many :swipes, dependent: :destroy
  has_many :recommendations, dependent: :destroy
  has_many :watchlist_entries, dependent: :destroy
  has_many :streaming_availabilities, dependent: :destroy
  has_many :title_releases, dependent: :destroy

  validates :title, :kind, :tmdb_id, presence: true
  validates :tmdb_id, uniqueness: { scope: :kind }
  validates :runtime, :number_of_seasons, :number_of_episodes, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true

  def display_title = title

  # The address of the poster of TMDB at the given width, nothing when TMDB has no poster.
  def poster_url(width: DEFAULT_POSTER_WIDTH) = image_url(poster_path, width)

  # The address of the backdrop of TMDB at the given width, nothing when TMDB has no backdrop.
  def backdrop_url(width: DEFAULT_BACKDROP_WIDTH) = image_url(backdrop_path, width)

  private

  def image_url(path, width)
    "#{IMAGE_BASE_URL}/w#{width}#{path}" if path.present?
  end
end
