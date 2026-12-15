# The films and series released over a period, day by day, for the calendar page.
# Films come from their release dates in a country; series from their first and next broadcasts.
# A kind ("movie" or "tv") keeps only the films or only the series.
class ReleaseCalendar
  SHOWN_RELEASE_TYPES = %w[theatrical theatrical_limited digital].freeze

  Release = Data.define(:title, :label, :date)

  Day = Data.define(:date, :releases) do
    def today? = date == Date.current
  end

  def initialize(country_code:, period: ReleasePeriod.new, kind: nil)
    @country_code = country_code
    @period = period
    @kind = kind
  end

  def days
    @days ||= period.dates.map do |date|
      Day.new(date: date, releases: most_popular_first(releases_by_date.fetch(date, [])))
    end
  end

  def count = releases.size

  def empty? = releases.empty?

  private

  attr_reader :country_code, :period, :kind

  def releases
    @releases ||= (films? ? film_releases : []) + (series? ? series_premieres + next_episodes : [])
  end

  def films? = kind != "tv"

  def series? = kind != "movie"

  def releases_by_date
    @releases_by_date ||= releases.group_by(&:date)
  end

  def most_popular_first(entries)
    entries.sort_by { |release| [ -release.title.popularity.to_f, release.title.id ] }
  end

  def film_releases
    TitleRelease.where(country_code: country_code, release_type: SHOWN_RELEASE_TYPES, release_date: period.dates)
                .includes(:title)
                .map { |release| Release.new(title: release.title, label: release.release_type.to_sym, date: release.release_date) }
  end

  def series_premieres
    series.where(release_date: period.dates).map do |title|
      Release.new(title: title, label: :series_premiere, date: title.release_date)
    end
  end

  # A series whose next broadcast is its first one is only listed as a premiere.
  def next_episodes
    series.where(next_air_date: period.dates).reject { |title| title.release_date == title.next_air_date }.map do |title|
      Release.new(title: title, label: :next_episode, date: title.next_air_date)
    end
  end

  def series = Title.from_tmdb.where(kind: "tv")
end
