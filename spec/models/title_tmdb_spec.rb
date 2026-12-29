require "rails_helper"

RSpec.describe Title do
  describe ".from_tmdb" do
    it "lists the titles that come from TMDB and leaves out those that come from AniList" do
      from_tmdb = create(:title, :tmdb_movie)
      create(:title, :anilist)

      expect(described_class.from_tmdb).to contain_exactly(from_tmdb)
    end
  end

  describe "#poster_url" do
    it "gives the address of the poster at the width of a card" do
      title = build(:title, :tmdb_movie, poster_path: "/chihiro.jpg")

      expect(title.poster_url).to eq("https://image.tmdb.org/t/p/w342/chihiro.jpg")
    end

    it "gives the address of the poster at another width" do
      title = build(:title, :tmdb_movie, poster_path: "/chihiro.jpg")

      expect(title.poster_url(width: 500)).to eq("https://image.tmdb.org/t/p/w500/chihiro.jpg")
    end

    it "gives nothing when TMDB has no poster" do
      expect(build(:title, :tmdb_movie, poster_path: nil).poster_url).to be_nil
    end
  end
end
