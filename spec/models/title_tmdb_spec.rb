require "rails_helper"

RSpec.describe Title do
  describe "#poster_url" do
    it "gives the address of the poster at the width of a card" do
      title = build(:title, poster_path: "/chihiro.jpg")

      expect(title.poster_url).to eq("https://image.tmdb.org/t/p/w342/chihiro.jpg")
    end

    it "gives the address of the poster at another width" do
      title = build(:title, poster_path: "/chihiro.jpg")

      expect(title.poster_url(width: 500)).to eq("https://image.tmdb.org/t/p/w500/chihiro.jpg")
    end

    it "gives nothing when TMDB has no poster" do
      expect(build(:title, poster_path: nil).poster_url).to be_nil
    end
  end
end
