require "rails_helper"

RSpec.describe Tmdb::TitleEnricher do
  subject(:enricher) { described_class.new(client: client, availabilities: availabilities) }

  let(:client) { instance_double(Tmdb::Client, details: sheet) }
  let(:availabilities) { instance_double(Tmdb::AvailabilityImporter, replace_offers: links) }
  let(:sheet) { JSON.parse(file_fixture("tmdb/details_movie.json").read) }
  let(:links) { { "FR" => "https://www.themoviedb.org/movie/603/watch?locale=FR" } }
  let(:title) { create(:title, anilist_id: nil, title_romaji: nil, kind: "movie", tmdb_id: 603, title: "Matrix") }

  def keywords_of(record)
    record.reload.keywords.pluck(:tmdb_keyword_id, :name)
  end

  describe "#enrich" do
    it "asks TMDB for the sheet of the title" do
      enricher.enrich(title)

      expect(client).to have_received(:details).with(media_type: "movie", tmdb_id: 603)
    end

    it "returns the title" do
      expect(enricher.enrich(title)).to eq(title)
    end

    it "attaches the keywords of a film" do
      enricher.enrich(title)

      expect(keywords_of(title)).to eq([ [ 310, "artificial intelligence" ] ])
    end

    it "reuses a keyword that is already known" do
      known = create(:keyword, tmdb_keyword_id: 310, name: "artificial intelligence")

      expect { enricher.enrich(title) }.not_to change(Keyword, :count)
      expect(title.reload.keywords).to eq([ known ])
    end

    it "drops the keywords that TMDB no longer lists" do
      title.keywords << create(:keyword)

      enricher.enrich(title)

      expect(keywords_of(title)).to eq([ [ 310, "artificial intelligence" ] ])
    end

    it "has the offers stored from the providers of the sheet" do
      enricher.enrich(title)

      expect(availabilities).to have_received(:replace_offers).with(title, sheet.dig("watch/providers", "results"))
    end

    it "stores the watch pages that come back" do
      enricher.enrich(title)

      expect(title.reload.watch_links).to eq(links)
    end

    it "dates the synchronization and the enrichment" do
      enricher.enrich(title)

      expect(title.reload).to have_attributes(synced_at: be_present, enriched_at: be_present)
    end

    context "when the sheet has no keywords and no providers" do
      let(:sheet) { JSON.parse(file_fixture("tmdb/details_movie.json").read).except("keywords", "watch/providers") }

      it "attaches nothing and stores no offer" do
        enricher.enrich(title)

        expect(title.reload.keywords).to be_empty
        expect(availabilities).to have_received(:replace_offers).with(title, {})
      end
    end

    context "for a series" do
      let(:sheet) { JSON.parse(file_fixture("tmdb/details_tv.json").read) }
      let(:title) { create(:title, anilist_id: nil, title_romaji: nil, kind: "tv", tmdb_id: 209_867, title: "Frieren") }

      it "asks TMDB for the sheet of a series" do
        enricher.enrich(title)

        expect(client).to have_received(:details).with(media_type: "tv", tmdb_id: 209_867)
      end

      it "reads the keywords where TMDB puts them for a series" do
        enricher.enrich(title)

        expect(keywords_of(title)).to eq([ [ 210_024, "anime" ] ])
      end
    end

    context "when TMDB fails" do
      before { allow(client).to receive(:details).and_raise(Tmdb::ConnectionError, "Could not reach TMDB: down") }

      it "raises the error and leaves the title as it was" do
        expect { enricher.enrich(title) }.to raise_error(Tmdb::ConnectionError)
        expect(title.reload.enriched_at).to be_nil
      end
    end

    context "when the offers cannot be stored" do
      before { allow(availabilities).to receive(:replace_offers).and_raise(ActiveRecord::RecordNotSaved, "boom") }

      it "does not keep the keywords either" do
        expect { enricher.enrich(title) }.to raise_error(ActiveRecord::RecordNotSaved)

        expect(title.reload.keywords).to be_empty
        expect(title.enriched_at).to be_nil
      end
    end
  end
end
