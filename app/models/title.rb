class Title < ApplicationRecord
  enum :format, {
    tv: "TV",
    tv_short: "TV_SHORT",
    movie: "MOVIE",
    special: "SPECIAL",
    ova: "OVA",
    ona: "ONA",
    music: "MUSIC"
  }, prefix: true, validate: { allow_nil: true }

  enum :airing_status, {
    finished: "FINISHED",
    releasing: "RELEASING",
    not_yet_released: "NOT_YET_RELEASED",
    cancelled: "CANCELLED",
    hiatus: "HIATUS"
  }, prefix: :airing, validate: { allow_nil: true }

  enum :season, {
    winter: "WINTER",
    spring: "SPRING",
    summer: "SUMMER",
    fall: "FALL"
  }, prefix: true, validate: { allow_nil: true }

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

  validates :anilist_id, presence: true, unless: :from_tmdb?
  validates :anilist_id, uniqueness: true, allow_nil: true
  validates :title_romaji, presence: true, unless: :from_tmdb?
  validates :title, :kind, presence: true, if: :from_tmdb?
  validates :tmdb_id, uniqueness: { scope: :kind }, allow_nil: true
  validates :average_score, numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 100 }, allow_nil: true
  validates :episodes, :duration, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  validates :runtime, :number_of_seasons, :number_of_episodes, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true

  def display_title
    title.presence || title_english.presence || title_romaji
  end

  # The address of the poster of TMDB at the given width, nothing when TMDB has no poster.
  def poster_url(width: DEFAULT_POSTER_WIDTH) = image_url(poster_path, width)

  # The address of the backdrop of TMDB at the given width, nothing when TMDB has no backdrop.
  def backdrop_url(width: DEFAULT_BACKDROP_WIDTH) = image_url(backdrop_path, width)

  private

  def image_url(path, width)
    "#{IMAGE_BASE_URL}/w#{width}#{path}" if path.present?
  end

  def from_tmdb?
    tmdb_id.present?
  end
end
