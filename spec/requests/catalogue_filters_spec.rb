require "rails_helper"

RSpec.describe "Catalogue filters", type: :request do
  def page_of(response)
    Capybara.string(response.body)
  end

  def titles
    page_of(response).all("[data-role='catalogue-item'] h2").map { |node| node.text.strip }
  end

  def query_of(href)
    Rack::Utils.parse_nested_query(URI.parse(href).query)
  end

  describe "GET /catalogue with filters" do
    it "lists only the anime of the asked format" do
      create(:title, :tmdb_movie, title: "Series", kind: "tv")
      create(:title, :tmdb_movie, title: "Film", kind: "movie")

      get catalogue_path, params: { kinds: %w[movie] }

      expect(titles).to eq(%w[Film])
    end

    it "lists only the anime of every asked genre" do
      action = create(:genre, name: "Action")
      comedy = create(:genre, name: "Comedy")
      create(:title, :tmdb_movie, title: "Both", genres: [ action, comedy ])
      create(:title, :tmdb_movie, title: "Only action", genres: [ action ])

      get catalogue_path, params: { genre_ids: [ action.id, comedy.id ] }

      expect(titles).to eq(%w[Both])
    end

    it "combines the filters with the search" do
      create(:title, :tmdb_movie, title: "Monster", kind: "tv")
      create(:title, :tmdb_movie, title: "Monster film", kind: "movie")
      create(:title, :tmdb_movie, title: "Other", kind: "tv")

      get catalogue_path, params: { q: "monster", kinds: %w[tv] }

      expect(titles).to eq(%w[Monster])
    end

    it "filters by rating and by years" do
      create(:title, :tmdb_movie, title: "Old and done", vote_average: 8, release_date: Date.new(1995, 6, 15))
      create(:title, :tmdb_movie, title: "Recent and done", vote_average: 8, release_date: Date.new(2020, 6, 15))
      create(:title, :tmdb_movie, title: "Recent and ongoing", vote_average: 5, release_date: Date.new(2020, 6, 15))

      get catalogue_path, params: { min_rating: "7", year_from: "2000", year_to: "2026" }

      expect(titles).to eq([ "Recent and done" ])
    end

    it "ignores values it does not know" do
      create(:title, :tmdb_movie, title: "Alpha")
      create(:title, :tmdb_movie, title: "Beta")

      get catalogue_path, params: { kinds: %w[banana], min_rating: "banana", year_from: "abc", genre_ids: %w[abc] }

      expect(titles).to match_array(%w[Alpha Beta])
    end

    it "ignores filters that are not lists or texts" do
      create(:title, :tmdb_movie, title: "Alpha")

      get catalogue_path, params: { kinds: { "a" => "tv" }, min_rating: [ "7" ] }

      expect(titles).to eq(%w[Alpha])
    end
  end

  describe "the filters through the pages" do
    before { create_list(:title, 13, :tmdb_movie, kind: "tv") }

    it "keeps them in the address of the next page" do
      create(:title, :tmdb_movie, kind: "movie")

      get catalogue_path, params: { kinds: %w[tv], q: "" }
      next_link = page_of(response).first("a[rel='next']")

      expect(query_of(next_link[:href])).to include("page" => "2", "kinds" => %w[tv])
    end

    it "keeps them in the load more link" do
      get catalogue_path, params: { kinds: %w[tv], min_rating: "" }
      more_link = page_of(response).first("a.na-load-more__button", visible: :all)

      expect(query_of(more_link[:href])).to include("page" => "2", "kinds" => %w[tv])
    end

    it "keeps them in the load more link of a turbo stream" do
      create_list(:title, 12, :tmdb_movie, kind: "tv")

      get catalogue_path(page: 2, kinds: %w[tv]), headers: { "Accept" => "text/vnd.turbo-stream.html" }

      expect(response.body).to include("kinds%5B%5D=tv")
    end

    it "does not count the anime that are filtered out" do
      create_list(:title, 5, :tmdb_movie, kind: "movie")

      get catalogue_path, params: { kinds: %w[movie] }

      expect(titles.size).to eq(5)
      expect(page_of(response)).to have_no_css("a[rel='next']")
    end
  end
end
