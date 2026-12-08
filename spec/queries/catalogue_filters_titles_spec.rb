require "rails_helper"

RSpec.describe CatalogueFilters do
  def filters_from(params) = described_class.from_params(params)

  describe "kinds" do
    it "has none by default" do
      expect(filters_from(nil).kinds).to eq([])
    end

    it "keeps the kinds it knows, once each" do
      expect(filters_from({ kinds: %w[movie tv movie] }).kinds).to eq(%w[movie tv])
    end

    it "ignores a kind it does not know" do
      expect(filters_from({ kinds: %w[movie book] }).kinds).to eq(%w[movie])
    end

    it "reads a single text as a list" do
      expect(filters_from({ kinds: "tv" }).kinds).to eq(%w[tv])
    end
  end

  describe "minimum rating" do
    it "has none by default" do
      expect(filters_from(nil).min_rating).to be_nil
    end

    it "keeps one of the offered steps" do
      expect(filters_from({ min_rating: "7" }).min_rating).to eq(7)
    end

    it "ignores a step that is not offered" do
      %w[0 4 11 abc].each do |value|
        expect(filters_from({ min_rating: value }).min_rating).to be_nil
      end
    end

    it "ignores what is not a text" do
      expect(filters_from({ min_rating: [ "7" ] }).min_rating).to be_nil
    end
  end

  describe "years" do
    it "ignores a year out of the range of the catalogue" do
      filters = filters_from({ year_from: "12", year_to: "99999" })

      expect([ filters.year_from, filters.year_to ]).to eq([ nil, nil ])
    end
  end

  describe "#to_query_params" do
    it "carries the kinds and the minimum rating" do
      filters = filters_from({ kinds: %w[movie], min_rating: "7" })

      expect(filters.to_query_params).to eq(kinds: %w[movie], min_rating: 7)
    end
  end

  describe "#without" do
    it "removes one kind" do
      filters = filters_from({ kinds: %w[movie tv] })

      expect(filters.without(:kinds, "movie").kinds).to eq(%w[tv])
    end

    it "removes the minimum rating" do
      expect(filters_from({ min_rating: "7" }).without(:min_rating).min_rating).to be_nil
    end
  end
end
