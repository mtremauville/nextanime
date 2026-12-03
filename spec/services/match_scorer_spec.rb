require "rails_helper"

RSpec.describe MatchScorer do
  def keyword_named(name)
    Keyword.find_by(name: name) || create(:keyword, name: name)
  end

  def anime_with(genres: [], keywords: [])
    anime = create(:title, genres: genres.map { |name| create(:genre, name: name) })
    keywords.each { |name| create(:title_keyword, title: anime, keyword: keyword_named(name)) }
    anime.reload
  end

  def profile_with(genres: {}, keywords: {})
    TasteProfile.new(genre_weights: genres, keyword_weights: keywords)
  end

  describe "#call" do
    it "gives 1 to an anime made only of what the profile loves" do
      profile = profile_with(genres: { "Action" => 1.0 }, keywords: { "Time Loop" => 1.0 })
      anime = anime_with(genres: [ "Action" ], keywords: [ "Time Loop" ])

      expect(described_class.new(profile).call(anime)).to eq(1.0)
    end

    it "gives 0 to an anime made only of what the profile rejects" do
      profile = profile_with(genres: { "Action" => -1.0 }, keywords: { "Time Loop" => -1.0 })
      anime = anime_with(genres: [ "Action" ], keywords: [ "Time Loop" ])

      expect(described_class.new(profile).call(anime)).to eq(0.0)
    end

    it "stays neutral for an anime the profile knows nothing about" do
      profile = profile_with(genres: { "Action" => 1.0 }, keywords: { "Time Loop" => 1.0 })
      anime = anime_with(genres: [ "Romance" ], keywords: [ "School" ])

      expect(described_class.new(profile).call(anime)).to eq(0.5)
    end

    it "stays neutral for an anime without genres and keywords" do
      expect(described_class.new(profile_with).call(anime_with)).to eq(0.5)
    end

    it "averages the genres, an unknown genre counting for nothing" do
      profile = profile_with(genres: { "Action" => 1.0 })
      anime = anime_with(genres: [ "Action", "Drama" ])

      expect(described_class.new(profile).call(anime)).to be_within(0.0001).of(0.75)
    end

    it "averages the keywords, an unknown keyword counting for nothing" do
      profile = profile_with(keywords: { "Time Loop" => 1.0 })
      anime = anime_with(keywords: [ "Time Loop", "School" ])

      expect(described_class.new(profile).call(anime)).to be_within(0.0001).of(0.75)
    end

    it "balances the keywords the profile loves against those it rejects" do
      profile = profile_with(genres: { "Action" => 1.0 }, keywords: { "Time Loop" => 1.0, "School" => -1.0 })
      anime = anime_with(genres: [ "Action" ], keywords: [ "Time Loop", "School" ])

      expect(described_class.new(profile).call(anime)).to be_within(0.0001).of(0.7)
    end

    it "gives the keywords more say than the genres" do
      profile = profile_with(genres: { "Action" => 1.0 }, keywords: { "School" => -1.0 })
      anime = anime_with(genres: [ "Action" ], keywords: [ "School" ])

      expect(described_class.new(profile).call(anime)).to be_within(0.0001).of(0.4)
    end

    it "ranks an anime close to the taste above one far from it" do
      profile = profile_with(genres: { "Action" => 0.8, "Romance" => -0.8 })
      loved = anime_with(genres: [ "Action" ])
      rejected = anime_with(genres: [ "Romance" ])
      scorer = described_class.new(profile)

      expect(scorer.call(loved)).to be > scorer.call(rejected)
    end
  end

  describe "#percentage" do
    it "turns the score into a whole percentage" do
      profile = profile_with(keywords: { "Time Loop" => 0.5 })
      anime = anime_with(keywords: [ "Time Loop" ])

      expect(described_class.new(profile).percentage(anime)).to eq(75)
    end
  end

  describe "#scores" do
    let(:profile) do
      profile_with(
        genres: { "Action" => 1.0, "Drama" => -0.5, "Comedy" => 0.3 },
        keywords: { "Time Loop" => 0.8, "School" => -0.6 }
      )
    end
    let(:scorer) { described_class.new(profile) }
    let!(:animes) do
      [
        anime_with(genres: [ "Action", "Drama" ], keywords: [ "Time Loop", "School" ]),
        anime_with(genres: [ "Comedy" ]),
        anime_with(keywords: [ "Mecha" ]),
        anime_with
      ]
    end

    it "gives each anime the score that #call gives it" do
      expected = animes.to_h { |anime| [ anime.id, scorer.call(anime) ] }

      expect(scorer.scores(animes.map(&:id))).to eq(expected)
    end

    it "scores an anime from its genres and its keywords together" do
      anime_id = animes.first.id

      expect(scorer.scores([ anime_id ])[anime_id]).to be_within(0.0001).of(0.58)
    end

    it "gives 0.5 to an anime without genres and keywords" do
      expect(scorer.scores([ animes.last.id ])).to eq(animes.last.id => 0.5)
    end

    it "only scores the anime it is given" do
      expect(scorer.scores([ animes.first.id ]).keys).to eq([ animes.first.id ])
    end

    it "scores nothing when it is given nothing" do
      expect(scorer.scores([])).to eq({})
    end

    it "reads the genres and the keywords in two queries, whatever the number of anime" do
      queries = []
      counter = ->(*, payload) { queries << payload[:sql] unless payload[:name] == "SCHEMA" }

      ActiveSupport::Notifications.subscribed(counter, "sql.active_record") do
        scorer.scores(animes.map(&:id))
      end

      expect(queries.size).to eq(2)
    end
  end
end
