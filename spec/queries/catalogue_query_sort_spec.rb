require "rails_helper"

RSpec.describe CatalogueQuery, "sorting" do
  def titles_for(sort: nil, scorer: nil, **given)
    described_class.new(sort: sort, scorer: scorer, **given).call.animes.map(&:title)
  end

  describe "by popularity" do
    before do
      create(:title, :tmdb_movie, title: "Low", popularity: 10)
      create(:title, :tmdb_movie, title: "None", popularity: nil)
      create(:title, :tmdb_movie, title: "High", popularity: 50)
    end

    it "puts the most popular first and the anime without popularity last" do
      expect(titles_for(sort: "popularity")).to eq(%w[High Low None])
    end

    it "is the sort when none is asked" do
      expect(titles_for).to eq(%w[High Low None])
    end

    it "is the sort when the one asked is unknown" do
      expect(titles_for(sort: "banana")).to eq(%w[High Low None])
    end
  end

  describe "by score" do
    it "puts the best rated first, the unrated last, and the most popular among equals" do
      create(:title, :tmdb_movie, title: "Fine", vote_average: 7.0, popularity: 5)
      create(:title, :tmdb_movie, title: "Best", vote_average: 9.0, popularity: 1)
      create(:title, :tmdb_movie, title: "Fine and popular", vote_average: 7.0, popularity: 99)
      create(:title, :tmdb_movie, title: "Unrated", vote_average: nil, popularity: 500)

      expect(titles_for(sort: "score")).to eq([ "Best", "Fine and popular", "Fine", "Unrated" ])
    end
  end

  describe "by date" do
    it "puts the most recent first and the undated last" do
      create(:title, :tmdb_movie, title: "Old", release_date: Date.new(2010, 4, 1), popularity: 1)
      create(:title, :tmdb_movie, title: "Undated", release_date: nil, popularity: 2)
      create(:title, :tmdb_movie, title: "New", release_date: Date.new(2024, 10, 5), popularity: 3)

      expect(titles_for(sort: "recent")).to eq(%w[New Old Undated])
    end
  end

  describe "by title" do
    it "follows the title, whatever the case" do
      create(:title, :tmdb_movie, title: "Zebra", popularity: 1)
      create(:title, :tmdb_movie, title: "bravo", popularity: 2)
      create(:title, :tmdb_movie, title: "Charlie", popularity: 3)

      expect(titles_for(sort: "title")).to eq(%w[bravo Charlie Zebra])
    end
  end

  describe "by match" do
    let(:scores) { { "Low" => 0.2, "Top" => 0.9, "Tie, less popular" => 0.5, "Tie, more popular" => 0.5 } }
    let(:scorer) do
      instance_double(MatchScorer).tap do |double|
        allow(double).to receive(:scores) do |ids|
          Title.where(id: ids).to_h { |anime| [ anime.id, scores.fetch(anime.title) ] }
        end
      end
    end

    before do
      create(:title, :tmdb_movie, title: "Low", popularity: 100)
      create(:title, :tmdb_movie, title: "Top", popularity: 1)
      create(:title, :tmdb_movie, title: "Tie, less popular", popularity: 10)
      create(:title, :tmdb_movie, title: "Tie, more popular", popularity: 20)
    end

    it "puts the closest first, and the most popular among equals" do
      expect(titles_for(sort: "match", scorer: scorer)).to eq([ "Top", "Tie, more popular", "Tie, less popular", "Low" ])
    end

    it "pages through the sorted list" do
      expect(titles_for(sort: "match", scorer: scorer, per_page: 2)).to eq([ "Top", "Tie, more popular" ])
      expect(titles_for(sort: "match", scorer: scorer, per_page: 2, page: 2)).to eq([ "Tie, less popular", "Low" ])
    end

    it "only ranks what the search keeps, and counts it" do
      page = described_class.new(sort: "match", scorer: scorer, search: "Tie").call

      expect(page.animes.map(&:title)).to eq([ "Tie, more popular", "Tie, less popular" ])
      expect(page.total_count).to eq(2)
    end

    it "loads what a card needs beforehand" do
      anime = described_class.new(sort: "match", scorer: scorer).call.animes.first

      expect(anime.association(:genres)).to be_loaded
    end

    it "falls back to the popularity without a scorer" do
      expect(titles_for(sort: "match")).to eq([ "Low", "Tie, more popular", "Tie, less popular", "Top" ])
    end
  end

  describe ".sorts" do
    it "offers every sort when the match can be told" do
      expect(described_class.sorts(match: true)).to eq(%w[match popularity score recent title])
    end

    it "leaves out the match when it cannot be told" do
      expect(described_class.sorts(match: false)).to eq(%w[popularity score recent title])
    end
  end

  describe "the sort by match on a larger catalogue" do
    it "builds no keyword for the anime it ranks" do
      profile = TasteProfile.new(genre_weights: {}, keyword_weights: { "Time Loop" => 1.0 })
      keyword = create(:keyword, name: "Time Loop")
      5.times do |index|
        anime = create(:title, :tmdb_movie, popularity: 100 - index)
        create(:title_keyword, title: anime, keyword: keyword)
      end
      built = Hash.new(0)
      counter = ->(*, payload) { built[payload[:class_name]] += payload[:record_count] }

      ActiveSupport::Notifications.subscribed(counter, "instantiation.active_record") do
        CatalogueQuery.new(per_page: 2, sort: "match", scorer: MatchScorer.new(profile)).call
      end

      expect(built.values_at("TitleKeyword", "Keyword")).to eq([ 0, 0 ])
    end
  end
end
