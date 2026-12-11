require "rails_helper"

RSpec.describe SwipeDeckQuery do
  let(:action) { create(:genre, name: "Action") }
  let(:romance) { create(:genre, name: "Romance") }

  def title(**attributes)
    @next_tmdb_id = (@next_tmdb_id || 0) + 1
    defaults = { tmdb_id: @next_tmdb_id, poster_path: "/poster.jpg", kind: :movie, release_date: Date.new(2021, 1, 1) }
    create(:title, :tmdb_movie, **defaults.merge(attributes))
  end

  describe "#call" do
    it "returns at most the requested number of titles" do
      Array.new(5) { title }

      expect(described_class.new(size: 3).call.size).to eq(3)
    end

    it "builds a deck of 20 titles by default" do
      Array.new(30) { title }

      expect(described_class.new.call.size).to eq(20)
    end

    it "ignores the titles that do not come from TMDB" do
      from_tmdb = title
      create(:title, tmdb_id: nil, cover_image_url: "https://img.test/cover.jpg")

      expect(described_class.new.call).to eq([ from_tmdb ])
    end

    it "ignores the titles without a poster" do
      with_poster = title
      title(poster_path: nil)

      expect(described_class.new.call).to eq([ with_poster ])
    end

    it "draws only from the most popular titles" do
      stub_const("SwipeDeckQuery::CANDIDATES_LIMIT", 2)
      top = title(popularity: 100)
      middle = title(popularity: 50)
      title(popularity: 10)
      title(popularity: nil)

      expect(described_class.new.call).to contain_exactly(top, middle)
    end

    it "mixes the genres before repeating one" do
      title(genres: [ action ])
      title(genres: [ action ])
      other_genre = title(genres: [ romance ])

      expect(described_class.new(size: 2).call).to include(other_genre)
    end

    it "mixes movies and series" do
      title(kind: :movie)
      title(kind: :movie)
      series = title(kind: :tv)

      expect(described_class.new(size: 2).call).to include(series)
    end

    it "mixes the decades" do
      title(release_date: Date.new(2021, 4, 1))
      title(release_date: Date.new(2023, 4, 1))
      older = title(release_date: Date.new(1995, 4, 1))

      expect(described_class.new(size: 2).call).to include(older)
    end

    it "copes with a title that has no release date" do
      bare = title(release_date: nil)

      expect(described_class.new.call).to eq([ bare ])
    end

    it "returns the whole catalog when it is smaller than the deck" do
      titles = Array.new(3) { title }

      expect(described_class.new.call).to match_array(titles)
    end

    it "returns an empty deck for an empty catalog" do
      expect(described_class.new.call).to eq([])
    end
  end

  describe "randomness" do
    before { Array.new(10) { |index| title(popularity: index + 1) } }

    it "draws the same deck from the same random source" do
      first_draw = described_class.new(random: Random.new(1)).call
      second_draw = described_class.new(random: Random.new(1)).call

      expect(first_draw).to eq(second_draw)
    end

    it "draws a different deck from another random source" do
      first_draw = described_class.new(random: Random.new(1)).call
      second_draw = described_class.new(random: Random.new(2)).call

      expect(first_draw).not_to eq(second_draw)
    end
  end

  describe "choosing the kind" do
    let!(:movie) { title(kind: :movie) }
    let!(:series) { title(kind: :tv) }

    it "draws films and series when no kind is chosen" do
      expect(described_class.new.call).to contain_exactly(movie, series)
    end

    it "draws only films when films are chosen" do
      expect(described_class.new(kind: "movie").call).to contain_exactly(movie)
    end

    it "draws only series when series are chosen" do
      expect(described_class.new(kind: "tv").call).to contain_exactly(series)
    end
  end

  describe "excluding titles already swiped" do
    let!(:titles) { Array.new(3) { title } }

    it "keeps every title when nothing is excluded" do
      expect(described_class.new.call).to include(*titles)
    end

    it "leaves the excluded title out of the deck" do
      deck = described_class.new(excluding: [ titles.first.id ]).call

      expect(deck).not_to include(titles.first)
      expect(deck).to include(*titles.drop(1))
    end

    it "leaves nothing of the catalog when everything is excluded" do
      deck = described_class.new(excluding: titles.map(&:id)).call

      expect(deck.map(&:id) & titles.map(&:id)).to be_empty
    end
  end
end
