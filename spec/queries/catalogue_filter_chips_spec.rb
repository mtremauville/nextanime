require "rails_helper"

RSpec.describe CatalogueFilterChips do
  let(:thriller) { Genre.new(id: 4, name: "Thriller") }
  let(:drama) { Genre.new(id: 7, name: "Drame") }
  let(:genres) { [ thriller, drama ] }

  def chips_for(params)
    described_class.new(filters: CatalogueFilters.from_params(params), genres: genres).call
  end

  def labels_for(params) = chips_for(params).map(&:label)

  it "gives nothing when no filter is active" do
    expect(chips_for({})).to eq([])
  end

  it "gives one chip per selected genre, named after the genre" do
    expect(labels_for(genre_ids: %w[4 7])).to eq(%w[Thriller Drame])
  end

  it "gives no chip to a genre that does not exist" do
    expect(labels_for(genre_ids: %w[4 99])).to eq(%w[Thriller])
  end

  it "names a kind" do
    expect(labels_for(kinds: %w[movie])).to eq(%w[Film])
  end

  it "names the two years as a range" do
    expect(labels_for(year_from: "2000", year_to: "2010")).to eq([ "2000–2010" ])
  end

  it "names a first year alone" do
    expect(labels_for(year_from: "2000")).to eq([ "Depuis 2000" ])
  end

  it "names a last year alone" do
    expect(labels_for(year_to: "2010")).to eq([ "Jusqu'en 2010" ])
  end

  it "lists the genres, the kinds, the years and the minimum rating, in that order" do
    params = { genre_ids: %w[4], kinds: %w[movie], year_from: "2000", year_to: "2010", min_rating: "7" }

    expect(labels_for(params)).to eq([ "Thriller", "Film", "2000–2010", "Note d'au moins 7/10" ])
  end

  it "gives, with each chip, the filters that remain once it is removed" do
    chip = chips_for(genre_ids: %w[4 7], kinds: %w[movie]).first

    expect(chip.remaining.to_query_params).to eq(genre_ids: [ 7 ], kinds: [ "movie" ])
  end

  it "removes both years with the chip of the years" do
    chip = chips_for(year_from: "2000", year_to: "2010", min_rating: "7").find { |each| each.label == "2000–2010" }

    expect(chip.remaining.to_query_params).to eq(min_rating: 7)
  end

  describe "platform chips" do
    let(:crunchyroll) { CataloguePlatforms::Option.new(id: 5, name: "Crunchyroll", count: 120) }
    let(:netflix) { CataloguePlatforms::Option.new(id: 9, name: "Netflix", count: 90) }

    def platform_chips_for(params)
      described_class.new(filters: CatalogueFilters.from_params(params), genres: genres,
                          platforms: [ crunchyroll, netflix ]).call
    end

    it "gives one chip per selected platform, named after the platform" do
      expect(platform_chips_for(platform_ids: %w[5 9]).map(&:label)).to eq(%w[Crunchyroll Netflix])
    end

    it "gives no chip to a platform that is not listed" do
      expect(platform_chips_for(platform_ids: %w[5 99]).map(&:label)).to eq(%w[Crunchyroll])
    end

    it "gives, with a platform chip, the filters that remain once it is removed" do
      expect(platform_chips_for(platform_ids: %w[5 9]).first.remaining.platform_ids).to eq([ 9 ])
    end

    it "puts the platforms after the genres and before the kinds" do
      chips = platform_chips_for(genre_ids: %w[4], platform_ids: %w[5], kinds: %w[movie])

      expect(chips.map(&:label)).to eq(%w[Thriller Crunchyroll Film])
    end

    it "gives no platform chip when no list of platforms is given" do
      chips = described_class.new(filters: CatalogueFilters.from_params(platform_ids: %w[5]), genres: genres).call

      expect(chips).to eq([])
    end
  end
end
