require "rails_helper"

RSpec.describe Organisms::TitleHeroComponent, type: :component do
  let(:anime) do
    create(:title, :tmdb_movie, title: "Chainsaw Man", kind: "tv", release_date: Date.new(2022, 10, 12),
                   status: "Ended", number_of_seasons: 1, number_of_episodes: 12,
                   poster_path: "/poster.jpg", backdrop_path: "/backdrop.jpg",
                   genres: [ create(:genre, name: "Action"), create(:genre, name: "Surnaturel") ])
  end

  def render_hero(subject_anime = anime, **options)
    render_inline(described_class.new(anime: subject_anime, details: TitleDetails.new(subject_anime), **options))
  end

  it "makes the title the main heading" do
    render_hero

    expect(page).to have_css("h1", text: "Chainsaw Man")
  end

  it "describes the title above its name" do
    render_hero

    expect(page).to have_css(".na-anime-hero__eyebrow", text: "Série · 2022")
  end

  it "shows the seasons and the episodes of a series under the title" do
    render_hero

    expect(page).to have_css(".na-anime-hero__meta", text: "1 saison · 12 épisodes")
  end

  it "shows the duration of a film under the title" do
    render_hero(create(:title, :tmdb_movie, runtime: 136))

    expect(page).to have_css(".na-anime-hero__meta", text: "2 h 16")
  end

  it "shows nothing under the title of a film whose duration is unknown" do
    render_hero(create(:title, :tmdb_movie))

    expect(page).to have_no_css(".na-anime-hero__meta")
  end

  it "shows every genre as a pill" do
    render_hero

    expect(page).to have_css("span.na-tag", text: "Action")
    expect(page).to have_css("span.na-tag", text: "Surnaturel")
  end

  it "shows the poster and the backdrop of TMDB" do
    render_hero

    expect(page).to have_css("img.na-anime-hero__cover[src='https://image.tmdb.org/t/p/w500/poster.jpg']")
    expect(page).to have_css("img.na-anime-hero__banner-image[src='https://image.tmdb.org/t/p/w1280/backdrop.jpg']")
  end

  it "describes the poster for a screen reader" do
    render_hero

    expect(page).to have_css("img.na-anime-hero__cover[alt='Affiche de Chainsaw Man']")
  end

  it "falls back on gradients when the title has no image" do
    render_hero(create(:title, :tmdb_movie, poster_path: nil, backdrop_path: nil))

    expect(page).to have_no_css("img")
    expect(page).to have_css(".na-anime-hero__banner")
    expect(page).to have_css(".na-anime-hero__cover.na-poster--violet")
  end

  it "shows the match panel when the person has a match" do
    render_hero(match_percent: 91, reason: "Parce que tu aimes Action.")

    expect(page).to have_css(".na-match-panel__percent", text: "91%")
    expect(page).to have_text("Parce que tu aimes Action.")
  end

  it "has no match panel without a match" do
    render_hero

    expect(page).to have_no_css(".na-match-panel")
  end

  describe "actions" do
    it "shows the actions the page gives it" do
      render_inline(described_class.new(anime: anime, details: TitleDetails.new(anime))) do |hero|
        hero.with_actions { "Do something" }
      end

      expect(page).to have_css(".na-anime-hero__actions", text: "Do something")
    end

    it "shows no area for the actions when the page gives none" do
      render_hero

      expect(page).to have_no_css(".na-anime-hero__actions")
    end
  end
end
