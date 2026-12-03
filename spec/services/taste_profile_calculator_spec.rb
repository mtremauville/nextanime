require "rails_helper"

RSpec.describe TasteProfileCalculator do
  subject(:weights) { described_class.new(profile).call }

  let(:profile) { create(:taste_profile) }

  def genre_named(name)
    Genre.find_by(name: name) || create(:genre, name: name)
  end

  def keyword_named(name)
    Keyword.find_by(name: name) || create(:keyword, name: name)
  end

  def anime_with_genres(*names)
    create(:title).tap do |anime|
      names.each { |name| create(:title_genre, title: anime, genre: genre_named(name)) }
    end
  end

  def anime_with_keywords(*names)
    create(:title).tap do |anime|
      names.each { |name| create(:title_keyword, title: anime, keyword: keyword_named(name)) }
    end
  end

  def swipe(anime, liked:, on: profile)
    create(:swipe, taste_profile: on, title: anime, liked: liked)
  end

  context "without any swipe" do
    it "has no weight at all" do
      expect(weights).to eq(genre_weights: {}, keyword_weights: {})
    end
  end

  describe "genre weights" do
    it "gives a positive weight to a liked genre, smoothed for a single swipe" do
      swipe(anime_with_genres("Action"), liked: true)

      expect(weights[:genre_weights]).to eq("Action" => 0.3333)
    end

    it "gives a negative weight to a passed genre" do
      swipe(anime_with_genres("Action"), liked: false)

      expect(weights[:genre_weights]).to eq("Action" => -0.3333)
    end

    it "grows with the likes" do
      5.times { swipe(anime_with_genres("Action"), liked: true) }

      expect(weights[:genre_weights]).to eq("Action" => 0.7143)
    end

    it "reaches the strong affinity of a long series of likes" do
      24.times { swipe(anime_with_genres("Action"), liked: true) }

      expect(weights[:genre_weights]).to eq("Action" => 0.9231)
    end

    it "balances the likes against the passes" do
      3.times { swipe(anime_with_genres("Action"), liked: true) }
      swipe(anime_with_genres("Action"), liked: false)

      expect(weights[:genre_weights]).to eq("Action" => 0.3333)
    end

    it "counts every genre of the anime" do
      swipe(anime_with_genres("Action", "Drame"), liked: true)

      expect(weights[:genre_weights]).to eq("Action" => 0.3333, "Drame" => 0.3333)
    end

    it "weighs each genre on its own" do
      swipe(anime_with_genres("Action"), liked: true)
      swipe(anime_with_genres("Drame"), liked: false)

      expect(weights[:genre_weights]).to eq("Action" => 0.3333, "Drame" => -0.3333)
    end

    it "ignores the genres that were never swiped" do
      genre_named("Horreur")
      swipe(anime_with_genres("Action"), liked: true)

      expect(weights[:genre_weights]).not_to have_key("Horreur")
    end

    it "ignores the swipes of other profiles" do
      swipe(anime_with_genres("Action"), liked: true, on: create(:taste_profile))

      expect(weights[:genre_weights]).to eq({})
    end
  end

  describe "keyword weights" do
    it "gives a positive weight to a liked keyword, smoothed for a single swipe" do
      swipe(anime_with_keywords("time travel"), liked: true)

      expect(weights[:keyword_weights]).to eq("time travel" => 0.3333)
    end

    it "gives a negative weight to a passed keyword" do
      swipe(anime_with_keywords("time travel"), liked: false)

      expect(weights[:keyword_weights]).to eq("time travel" => -0.3333)
    end

    it "grows with the likes" do
      5.times { swipe(anime_with_keywords("time travel"), liked: true) }

      expect(weights[:keyword_weights]).to eq("time travel" => 0.7143)
    end

    it "balances the likes against the passes" do
      3.times { swipe(anime_with_keywords("time travel"), liked: true) }
      swipe(anime_with_keywords("time travel"), liked: false)

      expect(weights[:keyword_weights]).to eq("time travel" => 0.3333)
    end

    it "counts every keyword of the title" do
      swipe(anime_with_keywords("time travel", "dystopia"), liked: true)

      expect(weights[:keyword_weights]).to eq("time travel" => 0.3333, "dystopia" => 0.3333)
    end

    it "weighs each keyword on its own" do
      swipe(anime_with_keywords("time travel"), liked: true)
      swipe(anime_with_keywords("dystopia"), liked: false)

      expect(weights[:keyword_weights]).to eq("time travel" => 0.3333, "dystopia" => -0.3333)
    end

    it "leaves the genres alone" do
      swipe(anime_with_keywords("time travel"), liked: true)

      expect(weights[:genre_weights]).to eq({})
    end

    it "ignores the swipes of other profiles" do
      swipe(anime_with_keywords("time travel"), liked: true, on: create(:taste_profile))

      expect(weights[:keyword_weights]).to eq({})
    end
  end
end
