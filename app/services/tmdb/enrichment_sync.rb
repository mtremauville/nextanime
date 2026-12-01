module Tmdb
  # Enriches a list of titles and reports how it went.
  # A TMDB failure on one title does not stop the others.
  class EnrichmentSync
    DEFAULT_LIMIT = 100

    Failure = Data.define(:title, :error)

    Report = Data.define(:enriched, :failed) do
      def total
        enriched.size + failed.size
      end

      def to_s
        lines = [ "#{total} titles processed: #{enriched.size} enriched, #{failed.size} failed" ]
        lines.concat(failures) if failed.any?
        lines.join("\n")
      end

      private

      def failures
        [ "Failed:", *failed.map { |failure| "  - #{failure.title.display_title}: #{failure.error.message}" } ]
      end
    end

    def initialize(enricher: TitleEnricher.new)
      @enricher = enricher
    end

    def call(titles)
      enriched = []
      failed = []

      titles.each do |title|
        enriched << @enricher.enrich(title)
      rescue Error => error
        failed << Failure.new(title: title, error: error)
      end

      Report.new(enriched: enriched, failed: failed)
    end
  end
end
