# The short labels that describe an anime on a card: what it is,
# how long it runs and what it is about.
class TitleSummary
  MAX_GENRES = 3
  SEPARATOR = " · ".freeze

  def initialize(anime)
    @anime = anime
  end

  def badge = joined([ kind_label, anime.release_date&.year ])

  def meta = episodes_label

  def genre_labels = anime.genres.first(MAX_GENRES).map(&:name)

  private

  attr_reader :anime

  def kind_label
    I18n.t("titles.kinds.#{anime.kind}") if anime.kind
  end

  def episodes_label
    I18n.t("titles.episodes", count: anime.number_of_episodes) if anime.number_of_episodes
  end

  def joined(parts) = parts.compact.join(SEPARATOR).presence
end
