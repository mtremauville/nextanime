namespace :tmdb do
  desc "Enrich the most popular films and series still awaiting it with their keywords and offers from TMDB (default: 100): tmdb:enrich[limit]"
  task :enrich, [ :limit ] => :environment do |_task, args|
    limit = Integer(args[:limit] || Tmdb::EnrichmentSync::DEFAULT_LIMIT)

    $stdout.puts Tmdb::EnrichmentSync.new.call(Title.awaiting_enrichment.most_popular(limit)).to_s
  end

  desc "Refresh the films and series that were not enriched for a week, oldest first (default: 200): tmdb:sync[limit]"
  task :sync, [ :limit ] => :environment do |_task, args|
    limit = Integer(args[:limit] || TitleSyncJob::BATCH_SIZE)

    $stdout.puts TitleSyncJob.new.perform(limit).to_s
  end

  desc "Import the most popular films or series from TMDB into the catalogue: tmdb:import[movie|tv,pages] (default: 5 pages of 20 titles)"
  task :import, [ :kind, :pages ] => :environment do |_task, args|
    pages = Integer(args[:pages] || Tmdb::CatalogueImporter::DEFAULT_PAGES)
    raise ArgumentError, "The number of pages must be at least 1" unless pages.positive?

    $stdout.puts Tmdb::CatalogueImporter.new.import(kind: args[:kind], pages: 1..pages).to_s
  end

  desc "Import the films released in a country over a period from TMDB, with their release dates: tmdb:import_releases[from,to,country] (dates as 2026-01-01, country as FR, 92 days at most)"
  task :import_releases, [ :from, :to, :country ] => :environment do |_task, args|
    from, to, country = args.values_at(:from, :to, :country)
    raise ArgumentError, "Usage: tmdb:import_releases[from,to,country]" if [ from, to, country ].any?(&:blank?)

    report = Tmdb::ReleasesImporter.new.import(from: Date.iso8601(from), to: Date.iso8601(to), country: country.upcase)

    $stdout.puts report.to_s
  end
end
