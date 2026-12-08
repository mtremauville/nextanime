require "rails_helper"

RSpec.describe Tmdb::ReleasesImporter do
  subject(:importer) { described_class.new(client: client) }

  let(:client) { instance_double(Tmdb::Client) }
  let(:movies) { JSON.parse(file_fixture("tmdb/discover_movie.json").read).fetch("results") }
  let(:genres) { JSON.parse(file_fixture("tmdb/genres_movie.json").read).fetch("genres") }
  let(:period) { { from: Date.new(2026, 1, 1), to: Date.new(2026, 3, 31), country: "FR" } }
  let(:chihiro_sheet) do
    {
      "release_dates" => {
        "results" => [
          { "iso_3166_1" => "US", "release_dates" => [ { "type" => 3, "release_date" => "2026-03-01T00:00:00.000Z" } ] },
          { "iso_3166_1" => "FR", "release_dates" => [
            { "type" => 3, "release_date" => "2026-03-10T00:00:00.000Z" },
            { "type" => 4, "release_date" => "2026-03-20T00:00:00.000Z" },
            { "type" => 9, "release_date" => "2026-03-25T00:00:00.000Z" }
          ] }
        ]
      }
    }
  end
  let(:matrix_sheet) do
    {
      "release_dates" => {
        "results" => [ { "iso_3166_1" => "US", "release_dates" => [ { "type" => 3, "release_date" => "2026-02-01T00:00:00.000Z" } ] } ]
      }
    }
  end

  before do
    allow(client).to receive(:genres).with(media_type: "movie").and_return(genres)
    allow(client).to receive(:discover_releases).with(**period, page: 1).and_return(movies)
    allow(client).to receive(:discover_releases).with(**period, page: 2).and_return([])
    allow(client).to receive(:details).with(media_type: "movie", tmdb_id: 129).and_return(chihiro_sheet)
    allow(client).to receive(:details).with(media_type: "movie", tmdb_id: 603).and_return(matrix_sheet)
  end

  describe "#import" do
    it "creates the films of the period" do
      expect { importer.import(**period) }.to change(Title, :count).by(2)
    end

    it "stores the releases of the country by type and date" do
      importer.import(**period)

      chihiro = Title.find_by!(kind: "movie", tmdb_id: 129)
      expect(chihiro.title_releases.pluck(:release_type, :release_date)).to contain_exactly(
        [ "theatrical", Date.new(2026, 3, 10) ], [ "digital", Date.new(2026, 3, 20) ]
      )
    end

    it "leaves out the releases of the other countries and the types that TMDB does not list" do
      importer.import(**period)

      expect(TitleRelease.pluck(:country_code, :release_type)).to contain_exactly([ "FR", "theatrical" ], [ "FR", "digital" ])
    end

    it "keeps a film that has no release in the country" do
      importer.import(**period)

      expect(Title.find_by!(kind: "movie", tmdb_id: 603).title_releases).to be_empty
    end

    it "does not store a release twice" do
      importer.import(**period)

      expect { importer.import(**period) }.not_to change(TitleRelease, :count)
    end

    it "asks for the pages until an empty one" do
      importer.import(**period)

      expect(client).to have_received(:discover_releases).twice
    end

    it "reports what it created" do
      report = importer.import(**period)

      expect(report).to have_attributes(created: 2, updated: 0, releases: 2, failure: nil)
    end

    it "reports the films already known as updated, and no new release" do
      importer.import(**period)

      expect(importer.import(**period)).to have_attributes(created: 0, updated: 2, releases: 0)
    end

    it "summarises the import" do
      expect(importer.import(**period).to_s).to eq("2 films processed: 2 created, 0 updated, 2 releases created")
    end

    context "when TMDB fails on a sheet" do
      before do
        allow(client).to receive(:details).with(media_type: "movie", tmdb_id: 603)
                                          .and_raise(Tmdb::ResponseError.new("TMDB answered HTTP 500", status: 500))
      end

      it "stops there and keeps what was stored before" do
        report = importer.import(**period)

        expect(report).to have_attributes(created: 2, releases: 2)
        expect(report.failure).to have_attributes(page: 1, error: an_instance_of(Tmdb::ResponseError))
      end

      it "tells where it stopped" do
        expect(importer.import(**period).to_s).to end_with("Stopped at page 1: TMDB answered HTTP 500")
      end
    end

    describe "the period and the country" do
      before { allow(client).to receive(:discover_releases).and_return([]) }

      it "accepts a period of 92 days" do
        expect { importer.import(from: Date.new(2026, 1, 1), to: Date.new(2026, 4, 2), country: "FR") }.not_to raise_error
      end

      it "refuses a period of more than 92 days" do
        expect { importer.import(from: Date.new(2026, 1, 1), to: Date.new(2026, 4, 3), country: "FR") }
          .to raise_error(ArgumentError, /cannot exceed 92 days/)
      end

      it "refuses a period that ends before it starts" do
        expect { importer.import(from: Date.new(2026, 3, 1), to: Date.new(2026, 2, 28), country: "FR") }
          .to raise_error(ArgumentError, /end on or after its start/)
      end

      it "refuses a country code that is not two capital letters" do
        expect { importer.import(from: Date.new(2026, 1, 1), to: Date.new(2026, 1, 31), country: "fr") }
          .to raise_error(ArgumentError, /Unknown country code/)
      end

      it "asks TMDB nothing when it refuses" do
        importer.import(from: Date.new(2026, 3, 1), to: Date.new(2026, 2, 28), country: "FR") rescue nil

        expect(client).not_to have_received(:discover_releases)
      end
    end
  end
end
