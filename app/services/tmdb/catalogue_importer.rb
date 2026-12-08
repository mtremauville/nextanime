module Tmdb
  # Imports the films or the series that TMDB finds the most popular into the catalogue.
  # It stops at the first TMDB failure: the next pages would fail the same way.
  class CatalogueImporter
    TITLE_KEYS = {
      "movie" => { title: "title", original_title: "original_title", release_date: "release_date" },
      "tv" => { title: "name", original_title: "original_name", release_date: "first_air_date" }
    }.freeze
    SHARED_KEYS = %w[overview poster_path backdrop_path original_language vote_average vote_count popularity].freeze
    DEFAULT_PAGES = 5

    Failure = Data.define(:page, :error)

    Report = Data.define(:created, :updated, :failure) do
      def total
        created + updated
      end

      def to_s
        lines = [ "#{total} titles processed: #{created} created, #{updated} updated" ]
        lines << stop_message if failure
        lines.join("\n")
      end

      private

      def stop_message
        where = failure.page ? "at page #{failure.page}" : "before the first page"
        "Stopped #{where}: #{failure.error.message}"
      end
    end

    def initialize(client: Client.new)
      @client = client
    end

    def import(kind:, pages:)
      kind = media_kind(kind)
      counts = { created: 0, updated: 0 }
      page = nil

      genres_by_tmdb_id(kind) # read first, so that a failure is reported before the first page
      pages.each do |current_page|
        page = current_page
        results = @client.discover(media_type: kind, page: page)
        break if results.empty?

        store_results(kind: kind, results: results).each { |outcome, count| counts[outcome] += count }
      end

      Report.new(**counts, failure: nil)
    rescue Error => error
      Report.new(**counts, failure: Failure.new(page: page, error: error))
    end

    # Stores the results of a listing of TMDB. Returns how many titles were created and updated.
    def store_results(kind:, results:)
      kind = media_kind(kind)
      genres = genres_by_tmdb_id(kind)

      results.each_with_object({ created: 0, updated: 0 }) { |result, counts| counts[store(kind, result, genres)] += 1 }
    end

    private

    def media_kind(kind)
      value = kind.to_s
      raise ArgumentError, "Unknown media type: #{kind.inspect}" unless Client::MEDIA_TYPES.include?(value)

      value
    end

    def genres_by_tmdb_id(kind)
      @genres ||= {}
      @genres[kind] ||= @client.genres(media_type: kind).to_h { |genre| [ genre.fetch("id"), genre.fetch("name") ] }
    end

    # Returns :created or :updated.
    def store(kind, result, genres)
      title = Title.find_or_initialize_by(kind: kind, tmdb_id: result.fetch("id"))
      outcome = title.new_record? ? :created : :updated

      ApplicationRecord.transaction do
        title.update!(attributes_for(kind, result).merge(synced_at: Time.current))
        title.genres = genres_of(result, genres)
      end

      outcome
    end

    def attributes_for(kind, result)
      keys = TITLE_KEYS.fetch(kind)

      {
        title: result[keys[:title]],
        original_title: result[keys[:original_title]],
        release_date: result[keys[:release_date]].presence
      }.merge(result.slice(*SHARED_KEYS).symbolize_keys)
    end

    # A genre id that TMDB does not list is left out.
    def genres_of(result, genres)
      known_ids = result.fetch("genre_ids", []).select { |id| genres.key?(id) }

      known_ids.map { |id| Genre.from_tmdb(id: id, name: genres.fetch(id)) }
    end
  end
end
