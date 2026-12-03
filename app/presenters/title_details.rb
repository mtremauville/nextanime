# Everything the page of an anime shows, ready to display: the labels of its header,
# its keywords and the lines of its information card.
class TitleDetails
  MAX_KEYWORDS = 12
  INFORMATION_KEYS = %i[format episodes studio season status score].freeze

  def initialize(anime)
    @anime = anime
    @summary = TitleSummary.new(anime)
  end

  def eyebrow = joined([ summary.badge, status_label ], TitleSummary::SEPARATOR)

  def meta = summary.meta

  def genre_labels = anime.genres.map(&:name)

  def season_label = joined([ season_name, anime.season_year ], " ")

  def status_label
    I18n.t("titles.statuses.#{anime.airing_status}") if anime.airing_status
  end

  def score_label
    I18n.t("titles.score", score: anime.average_score) if anime.average_score
  end

  # TMDB ranks no keyword: they come in alphabetical order, the same on every visit.
  def keywords = anime.keywords.map(&:name).sort_by(&:downcase).first(MAX_KEYWORDS)

  def synopsis = anime.description.presence

  # Label and value pairs, in display order, without what is unknown.
  def information
    values = [ format_label, anime.episodes&.to_s, anime.main_studio&.name, season_label, status_label, score_label ]

    INFORMATION_KEYS.zip(values).filter_map do |key, value|
      [ I18n.t("titles.information.#{key}"), value ] if value.present?
    end
  end

  private

  attr_reader :anime, :summary

  def format_label
    I18n.t("titles.formats.#{anime.format}") if anime.format
  end

  def season_name
    I18n.t("titles.seasons.#{anime.season}") if anime.season
  end

  def joined(parts, separator) = parts.compact.join(separator).presence
end
