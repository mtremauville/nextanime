require "rails_helper"

# The catalogue counts what is watched through a platform: a rental or a purchase is paid for each title.
RSpec.describe "Streaming offers in the catalogue" do
  let(:netflix) { create(:streaming_platform, name: "Netflix", slug: "netflix") }
  let(:apple) { create(:streaming_platform, name: "Apple TV", slug: "apple-tv") }
  let(:streamed) { create(:title, :tmdb_movie, title: "Streamed film") }
  let(:rented) { create(:title, :tmdb_movie, title: "Rented film") }

  before do
    create(:streaming_availability, title: streamed, streaming_platform: netflix, offer_type: :flatrate)
    create(:streaming_availability, title: rented, streaming_platform: netflix, offer_type: :rent)
    create(:streaming_availability, title: rented, streaming_platform: apple, offer_type: :buy)
  end

  describe CataloguePlatforms do
    it "counts a title for a platform only when it can be streamed there" do
      options = described_class.new(country_code: "FR").call

      expect(options.map { |option| [ option.name, option.count ] }).to eq([ [ "Netflix", 1 ] ])
    end
  end

  describe PlatformsByTitle do
    it "lists only the platforms where a title can be streamed" do
      platforms = described_class.new(animes: [ streamed, rented ], country_code: "FR").call

      expect(platforms[streamed.id]).to eq([ netflix ])
      expect(platforms[rented.id]).to eq([])
    end
  end

  describe CatalogueQuery do
    it "finds the titles that can be streamed on the platform of the filter" do
      filters = CatalogueFilters.new(
        genre_ids: [], platform_ids: [ netflix.id ], kinds: [], min_rating: nil, year_from: nil, year_to: nil
      )
      query = described_class.new(page: nil, search: "", filters: filters, sort: "popularity", scorer: nil, country_code: "FR")

      expect(query.call.animes).to eq([ streamed ])
    end
  end
end
