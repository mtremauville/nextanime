# Everything the page of a film or of a series shows, ready to display: the labels of its header,
# its keywords and the lines of its information card.
class TitleDetails
  MAX_KEYWORDS = 12
  MINUTES_IN_HOUR = 60
  DATE_FORMAT = :title

  def initialize(anime)
    @anime = anime
    @summary = TitleSummary.new(anime)
  end

  def eyebrow = summary.badge

  # How long a film lasts, how many seasons and episodes a series has.
  def meta = joined(anime.kind_tv? ? [ seasons_phrase, episodes_phrase ] : [ runtime_label ])

  def genre_labels = anime.genres.map(&:name)

  # The statuses of TMDB are English words: those that are not translated are given as they come.
  def status_label
    return if anime.status.blank?

    I18n.t("titles.tmdb_statuses.#{anime.status.parameterize(separator: '_')}", default: anime.status)
  end

  # The vote of the viewers on TMDB, once somebody has voted: TMDB gives 0 without any vote.
  def rating_label
    return unless anime.vote_average && anime.vote_count.to_i.positive?

    I18n.t("titles.rating", rating: ActiveSupport::NumberHelper.number_to_rounded(anime.vote_average, precision: 1))
  end

  # TMDB ranks no keyword: they come in alphabetical order, the same on every visit.
  def keywords = anime.keywords.map(&:name).sort_by(&:downcase).first(MAX_KEYWORDS)

  def synopsis = anime.overview.presence

  # Label and value pairs, in display order, without what is unknown.
  def information
    rows = {
      release_key => format_date(anime.release_date),
      runtime: runtime_label,
      status: status_label,
      seasons: count_of(anime.number_of_seasons),
      episodes: count_of(anime.number_of_episodes),
      next_air_date: next_air_date_label,
      rating: rating_label
    }

    rows.filter_map { |key, value| [ I18n.t("titles.information.#{key}"), value ] if value.present? }
  end

  private

  attr_reader :anime, :summary

  def release_key = anime.kind_tv? ? :first_air_date : :release_date

  # TMDB gives 0 minutes when it does not know the duration.
  def runtime_label
    return unless anime.runtime&.positive?

    hours, minutes = anime.runtime.divmod(MINUTES_IN_HOUR)
    return I18n.t("titles.runtime.minutes", minutes: minutes) if hours.zero?
    return I18n.t("titles.runtime.hours", hours: hours) if minutes.zero?

    I18n.t("titles.runtime.hours_and_minutes", hours: hours, minutes: format("%02d", minutes))
  end

  def seasons_phrase
    I18n.t("titles.season_count", count: anime.number_of_seasons) if anime.number_of_seasons&.positive?
  end

  def episodes_phrase
    I18n.t("titles.episodes", count: anime.number_of_episodes) if anime.number_of_episodes&.positive?
  end

  # Seasons and episodes that TMDB leaves at 0 are not known yet.
  def count_of(number)
    number.to_s if number&.positive?
  end

  # The data of TMDB can be older than the page: a broadcast that is past is not shown as coming.
  def next_air_date_label
    date = anime.next_air_date
    format_date(date) if date && date >= Date.current
  end

  def format_date(date)
    I18n.l(date, format: DATE_FORMAT) if date
  end

  def joined(parts) = parts.compact.join(TitleSummary::SEPARATOR).presence
end
