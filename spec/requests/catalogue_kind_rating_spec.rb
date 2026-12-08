require "rails_helper"

RSpec.describe "Catalogue kind, rating and year filters", type: :request do
  def titles = Capybara.string(response.body).all("[data-role='catalogue-item'] h2").map { |heading| heading.text.strip }

  before do
    create(:title, :tmdb_movie, title: "A film", kind: "movie", vote_average: 8.0, popularity: 3)
    create(:title, :tmdb_movie, title: "A series", kind: "tv", vote_average: 6.0, popularity: 2)
  end

  it "lists only the films of the asked kind" do
    get catalogue_path, params: { kinds: %w[movie] }

    expect(titles).to eq([ "A film" ])
  end

  it "lists only the titles rated at least the minimum rating" do
    get catalogue_path, params: { min_rating: "7" }

    expect(titles).to eq([ "A film" ])
  end

  it "ignores a minimum rating that is not offered" do
    get catalogue_path, params: { min_rating: "1" }

    expect(titles).to eq([ "A film", "A series" ])
  end

  it "ignores a year that is out of range instead of failing" do
    get catalogue_path, params: { year_to: "99999" }

    expect(response).to have_http_status(:ok)
    expect(titles).to eq([ "A film", "A series" ])
  end
end
