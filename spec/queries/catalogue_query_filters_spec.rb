require "rails_helper"

RSpec.describe CatalogueQuery, "with filters" do
  def filters(**given)
    CatalogueFilters.new(**{ genre_ids: [], platform_ids: [], kinds: [], min_rating: nil, year_from: nil, year_to: nil }.merge(given))
  end

  def titles_for(search: nil, **given)
    described_class.new(filters: filters(**given), search: search).call.animes.map(&:title)
  end

  describe "without any filter" do
    it "lists every anime" do
      create(:title, :tmdb_movie, title: "Alpha")
      create(:title, :tmdb_movie, title: "Beta")

      expect(titles_for).to match_array(%w[Alpha Beta])
    end

    it "does not need filters at all" do
      create(:title, :tmdb_movie, title: "Alpha")

      expect(described_class.new.call.animes.map(&:title)).to eq(%w[Alpha])
    end
  end

  describe "genres" do
    let(:action) { create(:genre, name: "Action") }
    let(:comedy) { create(:genre, name: "Comedy") }

    before do
      create(:title, :tmdb_movie, title: "Both", genres: [ action, comedy ])
      create(:title, :tmdb_movie, title: "Only action", genres: [ action ])
      create(:title, :tmdb_movie, title: "No genre")
    end

    it "keeps the anime of one genre" do
      expect(titles_for(genre_ids: [ action.id ])).to match_array([ "Both", "Only action" ])
    end

    it "keeps only the anime that have every selected genre, once each" do
      expect(titles_for(genre_ids: [ action.id, comedy.id ])).to eq([ "Both" ])
    end

    it "finds nothing for a genre that does not exist" do
      expect(titles_for(genre_ids: [ 0 ])).to eq([])
    end
  end

  describe "several filters at once" do
    before do
      create(:title, :tmdb_movie, title: "Series of autumn", kind: "tv", vote_average: 8)
      create(:title, :tmdb_movie, title: "Film of autumn", kind: "movie", vote_average: 8)
      create(:title, :tmdb_movie, title: "Series of spring", kind: "tv", vote_average: 5)
    end

    it "keeps only the anime that fit all of them" do
      expect(titles_for(kinds: %w[tv], min_rating: 7)).to eq([ "Series of autumn" ])
    end

    it "works with the search" do
      expect(titles_for(search: "film", min_rating: 7)).to eq([ "Film of autumn" ])
    end
  end

  describe "the page" do
    before do
      create_list(:title, 3, :tmdb_movie, kind: "tv")
      create_list(:title, 2, :tmdb_movie, kind: "movie")
    end

    it "counts and splits only the anime that are kept" do
      page = described_class.new(filters: filters(kinds: %w[tv]), per_page: 2).call

      expect([ page.total_count, page.total_pages, page.animes.size ]).to eq([ 3, 2, 2 ])
    end
  end
end
