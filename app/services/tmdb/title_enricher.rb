module Tmdb
  # Completes an imported title with what only its sheet tells: its keywords, where to watch it
  # and the watch pages of TMDB. It costs one TMDB call.
  class TitleEnricher
    KEYWORDS_KEY = { "movie" => "keywords", "tv" => "results" }.freeze

    def initialize(client: Client.new, availabilities: AvailabilityImporter.new(client: client))
      @client = client
      @availabilities = availabilities
    end

    def enrich(title)
      sheet = @client.details(media_type: title.kind, tmdb_id: title.tmdb_id)
      now = Time.current

      ApplicationRecord.transaction do
        title.keywords = keywords_in(sheet, title.kind)
        watch_links = @availabilities.replace_offers(title, providers_in(sheet))
        title.update!(watch_links: watch_links, synced_at: now, enriched_at: now)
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

    def providers_in(sheet)
      sheet.dig("watch/providers", "results") || {}
    end
  end
end
