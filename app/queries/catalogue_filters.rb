class CatalogueFilters < Data.define(:genre_ids, :platform_ids, :kinds, :formats, :statuses, :season, :min_rating, :year_from, :year_to)
  FORMATS = %w[tv tv_short movie ova ona special].freeze
  STATUSES = %w[finished releasing not_yet_released].freeze
  SEASONS = %w[winter spring summer fall].freeze
  KINDS = %w[movie tv].freeze
  MIN_RATINGS = [ 5, 6, 7, 8 ].freeze
  YEARS = 1900..2100

  class << self
    def from_params(params)
      source = params || {}
      year_from, year_to = ordered(year(source[:year_from]), year(source[:year_to]))

      new(
        genre_ids: positive_integers(source[:genre_ids]),
        platform_ids: positive_integers(source[:platform_ids]),
        kinds: allowed(source[:kinds], KINDS),
        formats: allowed(source[:formats], FORMATS),
        statuses: allowed(source[:statuses], STATUSES),
        season: (source[:season] if SEASONS.include?(source[:season])),
        min_rating: rating(source[:min_rating]),
        year_from: year_from,
        year_to: year_to
      )
    end

    private

    def texts(value)
      Array.wrap(value).grep(String)
    end

    def allowed(value, choices)
      texts(value).select { |text| choices.include?(text) }.uniq
    end

    def integer(value)
      return unless value.is_a?(String)

      Integer(value, 10, exception: false)
    end

    def year(value)
      number = integer(value)
      number if YEARS.cover?(number)
    end

    def rating(value)
      number = integer(value)
      number if MIN_RATINGS.include?(number)
    end

    def positive_integers(value)
      texts(value).filter_map { |text| positive_integer(text) }.uniq
    end

    def positive_integer(text)
      number = integer(text)
      number if number&.positive?
    end

    def ordered(first, last)
      return [ last, first ] if first && last && first > last

      [ first, last ]
    end
  end

  def active?
    to_query_params.any?
  end

  def to_query_params
    to_h.reject { |_name, value| value.blank? }
  end

  # The same filters minus one: a value of a list, the season, or both years (:years).
  def without(name, value = nil)
    case name
    when :genre_ids, :platform_ids, :kinds, :formats, :statuses then with(name => public_send(name) - [ value ])
    when :season then with(season: nil)
    when :min_rating then with(min_rating: nil)
    when :years then with(year_from: nil, year_to: nil)
    else raise ArgumentError, "Unknown filter: #{name.inspect}"
    end
  end
end
