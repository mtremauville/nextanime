require "rails_helper"

RSpec.describe Tmdb::CatalogueImporter do
  subject(:importer) { described_class.new(client: client) }

  let(:client) { instance_double(Tmdb::Client) }
  let(:movies) { JSON.parse(file_fixture("tmdb/discover_movie.json").read).fetch("results") }
  let(:series) { JSON.parse(file_fixture("tmdb/discover_tv.json").read).fetch("results") }
  let(:movie_genres) { JSON.parse(file_fixture("tmdb/genres_movie.json").read).fetch("genres") }
  let(:tv_genres) { JSON.parse(file_fixture("tmdb/genres_tv.json").read).fetch("genres") }

  before do
    allow(client).to receive(:genres).with(media_type: "movie").and_return(movie_genres)
    allow(client).to receive(:genres).with(media_type: "tv").and_return(tv_genres)
    allow(client).to receive(:discover).with(media_type: "movie", page: 1).and_return(movies)
    allow(client).to receive(:discover).with(media_type: "tv", page: 1).and_return(series)
  end

  describe "#store_results" do
    it "creates a title for each result and counts them" do
      expect(importer.store_results(kind: :movie, results: movies)).to eq(created: 2, updated: 0)
    end

    it "counts the titles that are already known as updated" do
      importer.store_results(kind: :movie, results: movies)

      expect(importer.store_results(kind: :movie, results: movies)).to eq(created: 0, updated: 2)
    end

    it "asks TMDB for the genres only once" do
      2.times { importer.store_results(kind: :movie, results: movies) }

      expect(client).to have_received(:genres).with(media_type: "movie").once
    end

    it "refuses a media type that TMDB does not know" do
      expect { importer.store_results(kind: :book, results: []) }.to raise_error(ArgumentError, /Unknown media type/)
    end
  end

  describe "#import" do
    it "creates a title for each result of the page" do
      expect { importer.import(kind: :movie, pages: 1..1) }.to change(Title, :count).by(2)
    end

    it "stores what TMDB says of a film" do
      importer.import(kind: :movie, pages: 1..1)

      expect(Title.find_by(kind: "movie", tmdb_id: 129)).to have_attributes(
        title: "Le Voyage de Chihiro",
        original_title: "千と千尋の神隠し",
        overview: "Chihiro, dix ans, découvre un monde d'esprits.",
        poster_path: "/chihiro.jpg",
        backdrop_path: "/chihiro_backdrop.jpg",
        release_date: Date.new(2001, 7, 20),
        original_language: "ja",
        vote_average: 8.5,
        vote_count: 16_000,
        popularity: 98.4
      )
    end

    it "reads the name and the first air date of a series" do
      importer.import(kind: :tv, pages: 1..1)

      expect(Title.find_by(kind: "tv", tmdb_id: 209_867)).to have_attributes(
        title: "Frieren", original_title: "葬送のフリーレン", release_date: Date.new(2023, 9, 29)
      )
    end

    it "accepts the kind as a string, as a rake task gives it" do
      expect { importer.import(kind: "tv", pages: 1..1) }.to change(Title, :count).by(1)
    end

    it "links the genres of a title" do
      importer.import(kind: :movie, pages: 1..1)

      expect(Title.find_by(kind: "movie", tmdb_id: 603).genres.pluck(:name)).to contain_exactly("Action", "Science-Fiction")
    end

    it "leaves out a genre that is not in the list of TMDB" do
      importer.import(kind: :movie, pages: 1..1)

      expect(Title.find_by(kind: "movie", tmdb_id: 129).genres.pluck(:name)).to contain_exactly("Animation")
    end

    it "marks the date of the import" do
      importer.import(kind: :movie, pages: 1..1)

      expect(Title.find_by(kind: "movie", tmdb_id: 603).synced_at).to be_present
    end

    it "leaves the release date empty when TMDB sends an empty one" do
      allow(client).to receive(:discover).with(media_type: "movie", page: 1).and_return([ movies.first.merge("release_date" => "") ])

      importer.import(kind: :movie, pages: 1..1)

      expect(Title.find_by(kind: "movie", tmdb_id: 129).release_date).to be_nil
    end

    it "refreshes a title that is already there instead of duplicating it" do
      create(:title, :tmdb_movie, anilist_id: nil, title_romaji: nil, kind: "movie", tmdb_id: 603, title: "Old title")

      expect { importer.import(kind: :movie, pages: 1..1) }.to change(Title, :count).by(1)
      expect(Title.find_by(kind: "movie", tmdb_id: 603).title).to eq("Matrix")
    end

    it "imports every page asked" do
      allow(client).to receive(:discover).with(media_type: "movie", page: 2).and_return([ movies.first.merge("id" => 130) ])

      expect { importer.import(kind: :movie, pages: 1..2) }.to change(Title, :count).by(3)
    end

    it "stops when a page has no result" do
      allow(client).to receive(:discover).with(media_type: "movie", page: 2).and_return([])
      allow(client).to receive(:discover).with(media_type: "movie", page: 3).and_return(movies)

      importer.import(kind: :movie, pages: 1..3)

      expect(client).not_to have_received(:discover).with(media_type: "movie", page: 3)
    end

    it "refuses a kind other than movie or tv" do
      expect { importer.import(kind: :book, pages: 1..1) }.to raise_error(ArgumentError, /Unknown media type/)
    end

    it "counts the titles created and the titles updated" do
      create(:title, :tmdb_movie, anilist_id: nil, title_romaji: nil, kind: "movie", tmdb_id: 603, title: "Old title")

      report = importer.import(kind: :movie, pages: 1..1)

      expect(report).to have_attributes(created: 1, updated: 1, failure: nil)
    end

    context "when TMDB fails" do
      it "keeps the pages already imported and reports the failing page" do
        allow(client).to receive(:discover).with(media_type: "movie", page: 2).and_raise(Tmdb::RateLimitedError.new(retry_after: 3))
        allow(client).to receive(:discover).with(media_type: "movie", page: 3).and_return(movies)

        report = importer.import(kind: :movie, pages: 1..3)

        expect(report).to have_attributes(created: 2)
        expect(report.failure).to have_attributes(page: 2, error: an_instance_of(Tmdb::RateLimitedError))
        expect(client).not_to have_received(:discover).with(media_type: "movie", page: 3)
      end

      it "reports a failure on the list of genres before any page" do
        allow(client).to receive(:genres).with(media_type: "movie").and_raise(Tmdb::ConnectionError, "Could not reach TMDB: down")

        report = nil
        expect { report = importer.import(kind: :movie, pages: 1..1) }.not_to change(Title, :count)
        expect(report.failure).to have_attributes(page: nil, error: an_instance_of(Tmdb::ConnectionError))
      end
    end
  end

  describe Tmdb::CatalogueImporter::Report do
    it "tells how many titles were created and updated" do
      report = described_class.new(created: 40, updated: 20, failure: nil)

      expect(report.to_s).to eq("60 titles processed: 40 created, 20 updated")
    end

    it "tells where the import stopped" do
      failure = Tmdb::CatalogueImporter::Failure.new(page: 2, error: Tmdb::RateLimitedError.new(retry_after: 3))
      report = described_class.new(created: 20, updated: 0, failure: failure)

      expect(report.to_s).to eq("20 titles processed: 20 created, 0 updated\nStopped at page 2: TMDB rate limit reached")
    end

    it "tells when it stopped before the first page" do
      failure = Tmdb::CatalogueImporter::Failure.new(page: nil, error: Tmdb::ConnectionError.new("Could not reach TMDB: down"))
      report = described_class.new(created: 0, updated: 0, failure: failure)

      expect(report.to_s).to eq("0 titles processed: 0 created, 0 updated\nStopped before the first page: Could not reach TMDB: down")
    end
  end
end
