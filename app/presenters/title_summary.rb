# The short labels that describe an anime on a card: what it is,
# how long it runs and what it is about.
class TitleSummary
  MAX_GENRES = 3
  SEPARATOR = " · ".freeze

  def initialize(anime)
    @anime = anime
  end

  def badge = joined([ format_label, anime.start_date&.year ])

  def meta = episodes_label

  def genre_labels = anime.genres.first(MAX_GENRES).map(&:name)

  private

  attr_reader :anime

  def format_label
    I18n.t("titles.formats.#{anime.format}") if anime.format
  end

  def episodes_label
    I18n.t("titles.episodes", count: anime.episodes) if anime.episodes
  end

  def joined(parts) = parts.compact.join(SEPARATOR).presence
end
