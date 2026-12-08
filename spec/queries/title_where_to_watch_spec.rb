require "rails_helper"

RSpec.describe TitleWhereToWatch do
  subject(:where_to_watch) { described_class.new(anime: anime, country_code: "FR") }

  let(:watch_links) do
    { "FR" => "https://www.themoviedb.org/movie/1/watch?locale=FR", "BE" => "https://www.themoviedb.org/movie/1/watch?locale=BE" }
  end
  let(:enriched_at) { Time.current }
  let(:title) { "Dune" }
  let(:anime) do
    create(:title, anilist_id: nil, title_romaji: nil, kind: "movie", tmdb_id: 1,
                   title: title, watch_links: watch_links, enriched_at: enriched_at)
  end
  let(:crunchyroll) { create(:streaming_platform, name: "Crunchyroll", slug: "crunchyroll") }
  let(:netflix) { create(:streaming_platform, name: "Netflix", slug: "netflix") }
  let(:unlisted) { create(:streaming_platform, name: "Unlisted platform", slug: "unlisted-platform") }
  let(:sooner) { create(:streaming_platform, name: "Sooner", slug: "sooner") }

  def offer(platform, offer_type: :flatrate, country_code: "FR")
    create(:streaming_availability, title: anime, streaming_platform: platform, offer_type: offer_type, country_code: country_code)
  end

  describe "#entries" do
    it "lists the offers of the country only" do
      offer(crunchyroll)
      offer(netflix, country_code: "BE")

      expect(where_to_watch.entries.map(&:platform)).to eq([ crunchyroll ])
    end

    it "is empty when the country has no offer" do
      expect(where_to_watch.entries).to eq([])
    end

    it "gathers the offers of a platform in one entry, the best offer first" do
      offer(netflix, offer_type: :ads)
      offer(netflix)

      expect(where_to_watch.entries.map { |entry| [ entry.platform.name, entry.offer_types ] })
        .to eq([ [ "Netflix", %w[flatrate ads] ] ])
    end

    it "puts the platforms with the best offer first: subscription, free, free with ads" do
      offer(crunchyroll, offer_type: :free)
      offer(netflix, offer_type: :ads)
      offer(unlisted)

      expect(where_to_watch.entries.map { |entry| entry.platform.name })
        .to eq([ "Unlisted platform", "Crunchyroll", "Netflix" ])
    end

    it "sorts the platforms with the same best offer by name" do
      offer(netflix)
      offer(crunchyroll)

      expect(where_to_watch.entries.map { |entry| entry.platform.name }).to eq(%w[Crunchyroll Netflix])
    end

    it "gathers the subscription, the rental and the purchase of a platform in one entry" do
      offer(netflix, offer_type: :buy)
      offer(netflix, offer_type: :rent)
      offer(netflix)

      expect(where_to_watch.entries.map { |entry| [ entry.platform.name, entry.offer_types ] })
        .to eq([ [ "Netflix", %w[flatrate rent buy] ] ])
    end

    it "puts the platforms that only rent or sell the title after those that stream it" do
      offer(crunchyroll, offer_type: :buy)
      offer(netflix, offer_type: :rent)
      offer(unlisted, offer_type: :ads)

      expect(where_to_watch.entries.map { |entry| entry.platform.name })
        .to eq([ "Unlisted platform", "Netflix", "Crunchyroll" ])
    end

    it "links to the home page of the platform when it has no search, never to TMDB" do
      offer(sooner)

      expect(where_to_watch.entries.first.url).to eq("https://www.sooner.be")
    end

    context "when the platform has a search" do
      let(:title) { "Frieren Season 2" }

      it "searches the title as the catalogue shows it" do
        offer(netflix)

        expect(where_to_watch.entries.first.url).to eq(netflix.search_url("Frieren Season 2"))
      end
    end

    it "has no link when the platform has neither a search nor a home page" do
      offer(unlisted)

      expect(where_to_watch.entries.first.url).to be_nil
    end
  end

  describe "#tmdb_page_url" do
    it "gives the watch page of TMDB for the country" do
      expect(where_to_watch.tmdb_page_url).to eq("https://www.themoviedb.org/movie/1/watch?locale=FR")
    end

    context "when TMDB has no watch page for the country" do
      let(:watch_links) { { "BE" => "https://www.themoviedb.org/movie/1/watch?locale=BE" } }

      it "is nil" do
        expect(where_to_watch.tmdb_page_url).to be_nil
      end
    end

    context "when the title was never enriched" do
      let(:watch_links) { {} }
      let(:enriched_at) { nil }

      it "is nil" do
        expect(where_to_watch.tmdb_page_url).to be_nil
      end
    end
  end

  describe "#known?" do
    it "is true when the title was enriched" do
      expect(where_to_watch).to be_known
    end

    context "when the title was never enriched" do
      let(:enriched_at) { nil }

      it "is false" do
        expect(where_to_watch).not_to be_known
      end
    end
  end
end
