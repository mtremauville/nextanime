namespace :tmdb do
  desc "Import the streaming availabilities from TMDB for the most popular anime (default: 100) and print the match rate"
  task :import_availabilities, [ :limit ] => :environment do |_task, args|
    limit = Integer(args[:limit] || Tmdb::AvailabilitySync::DEFAULT_LIMIT)

    $stdout.puts Tmdb::AvailabilitySync.new.call(Title.most_popular(limit)).to_s
  end

  desc "Import the most popular films or series from TMDB into the catalogue: tmdb:import[movie|tv,pages] (default: 5 pages of 20 titles)"
  task :import, [ :kind, :pages ] => :environment do |_task, args|
    pages = Integer(args[:pages] || Tmdb::CatalogueImporter::DEFAULT_PAGES)
    raise ArgumentError, "The number of pages must be at least 1" unless pages.positive?

    $stdout.puts Tmdb::CatalogueImporter.new.import(kind: args[:kind], pages: 1..pages).to_s
  end
end
