module Tmdb
  # Imports the films released in a country over a period, with their release dates.
  # It stops at the first TMDB failure: the next calls would fail the same way.
  class ReleasesImporter
    MAX_DAYS = 92
    LAST_PAGE = 500
    RELEASE_TYPES = {
      1 => "premiere", 2 => "theatrical_limited", 3 => "theatrical", 4 => "digital", 5 => "physical", 6 => "tv"
    }.freeze

    Failure = Data.define(:page, :error)

    Report = Data.define(:created, :updated, :releases, :failure) do
      def to_s
        lines = [ "#{created + updated} films processed: #{created} created, #{updated} updated, #{releases} releases created" ]
        lines << "Stopped at page #{failure.page}: #{failure.error.message}" if failure
        lines.join("\n")
      end
    end

    def initialize(client: Client.new, catalogue: CatalogueImporter.new(client: client))
      @client = client
      @catalogue = catalogue
    end

    def import(from:, to:, country:)
      check_period(from, to)
      check_country(country)
      counts = { created: 0, updated: 0, releases: 0 }
      page = nil

      (1..LAST_PAGE).each do |current_page|
        page = current_page
        results = @client.discover_releases(from: from, to: to, country: country, page: page)
        break if results.empty?

        store_page(results, country, counts)
      end

      Report.new(**counts, failure: nil)
    rescue Error => error
      Report.new(**counts, failure: Failure.new(page: page, error: error))
    end

    private

    def check_period(from, to)
      raise ArgumentError, "The period must end on or after its start" if to < from
      raise ArgumentError, "The period cannot exceed #{MAX_DAYS} days" if (to - from).to_i + 1 > MAX_DAYS
    end

    def check_country(country)
      return if TitleRelease::COUNTRY_CODE_FORMAT.match?(country.to_s)

      raise ArgumentError, "Unknown country code: #{country.inspect}"
    end

    def store_page(results, country, counts)
      @catalogue.store_results(kind: "movie", results: results).each { |outcome, count| counts[outcome] += count }
      results.each { |result| counts[:releases] += store_releases(result.fetch("id"), country) }
    end

    # Returns how many releases were created.
    def store_releases(tmdb_id, country)
      title = Title.find_by!(kind: "movie", tmdb_id: tmdb_id)
      sheet = @client.details(media_type: "movie", tmdb_id: tmdb_id)

      release_entries(sheet, country).count { |entry| store_release(title, country, entry) }
    end

    def release_entries(sheet, country)
      of_country = Array(sheet.dig("release_dates", "results")).find { |entry| entry["iso_3166_1"] == country }

      of_country ? of_country.fetch("release_dates") : []
    end

    # A release of a type that TMDB does not list is left out. Returns whether a release was created.
    def store_release(title, country, entry)
      release_type = RELEASE_TYPES[entry["type"]]
      return false unless release_type

      release = title.title_releases.find_or_create_by!(
        country_code: country, release_type: release_type, release_date: Date.iso8601(entry.fetch("release_date"))
      )
      release.previously_new_record?
    end
  end
end
