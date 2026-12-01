require "rails_helper"

RSpec.describe MatchExplainer, type: :service do
  let(:profile_class) { Struct.new(:genre_weights, :keyword_weights) }
  let(:anime_class) { Struct.new(:genres, :keywords) }
  let(:named) { Struct.new(:name) }

  def anime_with(genres: [], keywords: [])
    anime_class.new(genres.map { |name| named.new(name) }, keywords.map { |name| named.new(name) })
  end

  def explain(anime, genre_weights: {}, keyword_weights: {})
    described_class.new(profile_class.new(genre_weights, keyword_weights)).call(anime)
  end

  it "names the keywords the profile loves, the most loved first" do
    anime = anime_with(keywords: [ "Gore", "Mind Games", "Thriller" ])
    weights = { "Gore" => 0.2, "Mind Games" => 0.9, "Thriller" => 0.5 }

    expect(explain(anime, keyword_weights: weights)).to eq("Parce que tu aimes Mind Games, Thriller et Gore.")
  end

  it "keeps three names at most and puts the keywords before the genres" do
    anime = anime_with(genres: [ "Drama" ], keywords: [ "Gore", "Mind Games", "Thriller" ])
    weights = { "Gore" => 0.2, "Mind Games" => 0.9, "Thriller" => 0.5 }

    sentence = explain(anime, genre_weights: { "Drama" => 1.0 }, keyword_weights: weights)

    expect(sentence).to eq("Parce que tu aimes Mind Games, Thriller et Gore.")
  end

  it "completes with the genres when there are few keywords in common" do
    anime = anime_with(genres: %w[Horror Drama], keywords: [ "Gore" ])

    sentence = explain(anime, genre_weights: { "Horror" => 0.8, "Drama" => 0.3 }, keyword_weights: { "Gore" => 0.4 })

    expect(sentence).to eq("Parce que tu aimes Gore, Horror et Drama.")
  end

  it "names the genres alone when no keyword is in common" do
    anime = anime_with(genres: [ "Horror" ], keywords: [ "Gore" ])

    expect(explain(anime, genre_weights: { "Horror" => 0.8 })).to eq("Parce que tu aimes Horror.")
  end

  it "joins two names with et" do
    anime = anime_with(genres: %w[Horror Drama])

    sentence = explain(anime, genre_weights: { "Horror" => 0.8, "Drama" => 0.3 })

    expect(sentence).to eq("Parce que tu aimes Horror et Drama.")
  end

  it "ignores what the profile rejects, is neutral about or does not know" do
    anime = anime_with(keywords: [ "Gore", "Ecchi", "Isekai" ])

    expect(explain(anime, keyword_weights: { "Gore" => -0.5, "Ecchi" => 0.0 })).to be_nil
  end

  it "says nothing about an anime without any genre or keyword" do
    expect(explain(anime_with)).to be_nil
  end
end
