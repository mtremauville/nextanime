require "rails_helper"

RSpec.describe CatalogueQuery do
  def titles_for(**params)
    page = described_class.new(filters: CatalogueFilters.from_params(params)).call
    page.animes.map(&:title)
  end

  def create_title(title, **attributes)
    create(:title, :tmdb_movie, title: title, **attributes)
  end

  describe "the kinds" do
    before do
      create_title("A film", kind: "movie")
      create_title("A series", kind: "tv")
    end

    it "lists every kind when none is asked" do
      expect(titles_for).to contain_exactly("A film", "A series")
    end

    it "keeps the films" do
      expect(titles_for(kinds: %w[movie])).to contain_exactly("A film")
    end

    it "keeps the series" do
      expect(titles_for(kinds: %w[tv])).to contain_exactly("A series")
    end

    it "keeps any of several kinds" do
      expect(titles_for(kinds: %w[movie tv])).to contain_exactly("A film", "A series")
    end
  end

  describe "the minimum rating" do
    before do
      create_title("Top", vote_average: 8.1)
      create_title("Exactly", vote_average: 7.0)
      create_title("Average", vote_average: 6.4)
      create_title("Unrated", vote_average: nil)
    end

    it "keeps the titles rated at least that much, the minimum included" do
      expect(titles_for(min_rating: "7")).to contain_exactly("Top", "Exactly")
    end

    it "leaves out the titles without a rating" do
      expect(titles_for(min_rating: "5")).not_to include("Unrated")
    end

    it "does not need a rating at all" do
      expect(titles_for).to include("Unrated")
    end
  end

  describe "the years of release" do
    before do
      create_title("Old", release_date: Date.new(1999, 12, 31))
      create_title("Start", release_date: Date.new(2000, 1, 1))
      create_title("Middle", release_date: Date.new(2005, 6, 15))
      create_title("End", release_date: Date.new(2010, 12, 31))
      create_title("Later", release_date: Date.new(2011, 1, 1))
      create_title("Undated", release_date: nil)
    end

    it "keeps the years from the first to the last, both included" do
      expect(titles_for(year_from: "2000", year_to: "2010")).to contain_exactly("Start", "Middle", "End")
    end

    it "keeps everything from a first year on" do
      expect(titles_for(year_from: "2010")).to contain_exactly("End", "Later")
    end

    it "keeps everything up to a last year" do
      expect(titles_for(year_to: "1999")).to contain_exactly("Old")
    end

    it "leaves out the titles without a date as soon as a year is asked" do
      expect(titles_for(year_from: "1900")).not_to include("Undated")
    end
  end
end
