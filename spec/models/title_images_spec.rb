require "rails_helper"

RSpec.describe Title, "images from TMDB" do
  describe "#backdrop_url" do
    it "points to the backdrop of TMDB at the default width" do
      title = build(:title, :tmdb_movie, backdrop_path: "/fond.jpg")

      expect(title.backdrop_url).to eq("https://image.tmdb.org/t/p/w1280/fond.jpg")
    end

    it "takes the width that is asked" do
      title = build(:title, :tmdb_movie, backdrop_path: "/fond.jpg")

      expect(title.backdrop_url(width: 780)).to eq("https://image.tmdb.org/t/p/w780/fond.jpg")
    end

    it "is empty when TMDB has no backdrop" do
      expect(build(:title, :tmdb_movie, backdrop_path: nil).backdrop_url).to be_nil
    end

    it "is empty when the backdrop is blank" do
      expect(build(:title, :tmdb_movie, backdrop_path: "").backdrop_url).to be_nil
    end
  end
end
