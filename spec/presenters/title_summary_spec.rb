require "rails_helper"

RSpec.describe TitleSummary do
  def anime_with(**attributes)
    create(:title, :tmdb_movie, release_date: nil, **attributes).reload
  end

  describe "#badge" do
    it "joins the kind and the year of the release" do
      anime = anime_with(kind: "tv", release_date: Date.new(2019, 4, 6))

      expect(described_class.new(anime).badge).to eq("Série · 2019")
    end

    it "keeps the kind alone when the date is unknown" do
      expect(described_class.new(anime_with(kind: "movie")).badge).to eq("Film")
    end

    it "is empty when the kind and the date are unknown" do
      anime = create(:title, kind: nil, release_date: nil)

      expect(described_class.new(anime).badge).to be_nil
    end
  end

  describe "#meta" do
    it "gives the number of episodes" do
      anime = anime_with(number_of_episodes: 12)

      expect(described_class.new(anime.reload).meta).to eq("12 épisodes")
    end

    it "uses the singular for a single episode" do
      expect(described_class.new(anime_with(number_of_episodes: 1)).meta).to eq("1 épisode")
    end

    it "is empty when the episodes are unknown" do
      expect(described_class.new(anime_with).meta).to be_nil
    end
  end

  describe "#genre_labels" do
    it "gives the names of the first three genres" do
      genres = %w[Action Drama Comedy Horror].map { |name| create(:genre, name: name) }
      anime = anime_with(genres: genres)

      expect(described_class.new(anime).genre_labels).to eq(%w[Action Drama Comedy])
    end
  end
end
