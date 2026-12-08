module Tmdb
  # Completes an imported title with what only its sheet tells: its keywords, where to watch it,
  # the watch pages of TMDB and its details (duration, status, seasons, next broadcast).
  # It costs one TMDB call.
  class TitleEnricher
    KEYWORDS_KEY = { "movie" => "keywords", "tv" => "results" }.freeze

    def initialize(client: Client.new, availabilities: AvailabilityImporter.new)
      @client = client
      @availabilities = availabilities
    end

    def enrich(title)
      sheet = @client.details(media_type: title.kind, tmdb_id: title.tmdb_id)
      now = Time.current

      ApplicationRecord.transaction do
        title.keywords = keywords_in(sheet, title.kind)
        watch_links = @availabilities.replace_offers(title, providers_in(sheet))
        stamps = { watch_links: watch_links, synced_at: now, enriched_at: now }
        title.update!(details_in(sheet).merge(stamps))
      end

      title
    end

    private

    # TMDB names the list of the keywords after the kind of the title.
    def keywords_in(sheet, kind)
      Array(sheet.dig("keywords", KEYWORDS_KEY.fetch(kind))).map do |keyword|
        Keyword.find_or_create_by!(tmdb_keyword_id: keyword.fetch("id")) do |new_keyword|
          new_keyword.name = keyword.fetch("name")
        end
      end
    end

    # What the sheet tells about the length of a film or about where a series stands.
    def details_in(sheet)
      {
        runtime: known_duration(sheet["runtime"]),
        status: sheet["status"].presence,
        number_of_seasons: sheet["number_of_seasons"],
        number_of_episodes: sheet["number_of_episodes"],
        next_air_date: sheet.dig("next_episode_to_air", "air_date")
      }
    end

    # TMDB sends 0 minutes when it does not know the duration.
    def known_duration(minutes)
      minutes if minutes.to_i.positive?
    end

    def providers_in(sheet)
      sheet.dig("watch/providers", "results") || {}
    end
  end
end
