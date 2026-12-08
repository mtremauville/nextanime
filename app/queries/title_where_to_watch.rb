# What the "where to watch" block of the page of a title shows for a country: the platforms that
# offer the title there, the best offers first, each with the link to watch it.
class TitleWhereToWatch
  Entry = Data.define(:platform, :offer_types, :url)

  # The best offer first: the offer types are ranked in the order of their enum.
  OFFER_RANK = StreamingAvailability.offer_types.keys.each_with_index.to_h.freeze

  def initialize(anime:, country_code:)
    @anime = anime
    @country_code = country_code
  end

  # Before its enrichment a title has no known offer: an empty list would not mean that it is
  # not available.
  def known?
    @anime.enriched_at.present?
  end

  def entries
    entries = offer_types_by_platform.map do |platform, offer_types|
      Entry.new(platform: platform, offer_types: offer_types, url: link_for(platform))
    end
    entries.sort_by { |entry| [ OFFER_RANK.fetch(entry.offer_types.first), entry.platform.name ] }
  end

  # TMDB gives no address on the platforms: its page lists the platforms and is credited as the source.
  def tmdb_page_url
    @anime.watch_links[@country_code]
  end

  private

  def offer_types_by_platform
    availabilities.group_by(&:streaming_platform).transform_values do |offers|
      offers.map(&:offer_type).sort_by { |offer_type| OFFER_RANK.fetch(offer_type) }
    end
  end

  def availabilities
    @anime.streaming_availabilities.where(country_code: @country_code).includes(:streaming_platform)
  end

  # TMDB gives no direct link: the search of the title on the platform is preferred to its home page.
  def link_for(platform)
    platform.search_url(@anime.display_title) || platform.homepage_url
  end
end
