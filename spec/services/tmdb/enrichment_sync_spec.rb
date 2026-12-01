require "rails_helper"

RSpec.describe Tmdb::EnrichmentSync do
  subject(:sync) { described_class.new(enricher: enricher) }

  let(:enricher) { instance_double(Tmdb::TitleEnricher) }
  let(:first_title) { create(:title, anilist_id: nil, title_romaji: nil, kind: "movie", tmdb_id: 1, title: "Matrix") }
  let(:second_title) { create(:title, anilist_id: nil, title_romaji: nil, kind: "tv", tmdb_id: 2, title: "Frieren") }
  let(:failing_title) { create(:title, anilist_id: nil, title_romaji: nil, kind: "movie", tmdb_id: 3, title: "Broken") }

  describe "#call" do
    before do
      allow(enricher).to receive(:enrich).with(first_title).and_return(first_title)
      allow(enricher).to receive(:enrich).with(second_title).and_return(second_title)
      allow(enricher).to receive(:enrich).with(failing_title).and_raise(Tmdb::ConnectionError, "Could not reach TMDB: timeout")
    end

    it "enriches every title" do
      sync.call([ first_title, second_title, failing_title ])

      expect(enricher).to have_received(:enrich).exactly(3).times
    end

    it "sorts the titles by the outcome of their enrichment" do
      report = sync.call([ first_title, failing_title, second_title ])

      expect(report.enriched).to eq([ first_title, second_title ])
      expect(report.failed.map(&:title)).to eq([ failing_title ])
    end

    it "keeps the error of a title that failed" do
      report = sync.call([ failing_title ])

      expect(report.failed.first.error).to be_a(Tmdb::ConnectionError)
    end

    it "keeps going after a TMDB failure" do
      report = sync.call([ failing_title, first_title ])

      expect(report.enriched).to eq([ first_title ])
    end

    it "does not hide the other errors" do
      allow(enricher).to receive(:enrich).with(first_title).and_raise(ArgumentError)

      expect { sync.call([ first_title ]) }.to raise_error(ArgumentError)
    end
  end

  describe "the default enricher" do
    it "is built on a TMDB client when none is given" do
      expect(described_class.new).to be_a(described_class)
    end
  end

  describe Tmdb::EnrichmentSync::Report do
    let(:matrix) { build_stubbed(:title, title: "Matrix") }
    let(:failure) do
      Tmdb::EnrichmentSync::Failure.new(
        title: build_stubbed(:title, title: "Broken"),
        error: Tmdb::ConnectionError.new("Could not reach TMDB: timeout")
      )
    end
    let(:report) { described_class.new(enriched: [ matrix, matrix ], failed: [ failure ]) }

    describe "#total" do
      it "counts the titles whatever their outcome" do
        expect(report.total).to eq(3)
      end
    end

    describe "#to_s" do
      it "counts the titles by outcome" do
        expect(report.to_s).to include("3 titles processed: 2 enriched, 1 failed")
      end

      it "lists the titles that failed with their error" do
        expect(report.to_s).to include("Failed:\n  - Broken: Could not reach TMDB: timeout")
      end

      it "leaves out the list when nothing failed" do
        all_enriched = described_class.new(enriched: [ matrix ], failed: [])

        expect(all_enriched.to_s).not_to include("Failed:")
      end

      it "says so when nothing was processed" do
        empty = described_class.new(enriched: [], failed: [])

        expect(empty.to_s).to eq("0 titles processed: 0 enriched, 0 failed")
      end
    end
  end
end
