require "rails_helper"

RSpec.describe Molecules::SwipeCardComponent, type: :component do
  subject(:render_card) { render_inline(described_class.new(anime: anime)) }

  let(:anime) do
    create(
      :title,
      :tmdb_movie,
      :with_poster,
      title: "Jujutsu Kaisen",
      kind: "tv",
      release_date: Date.new(2020, 10, 3),
      number_of_episodes: 24
    )
  end

  it "renders the title" do
    render_card

    expect(page).to have_css("h2", text: "Jujutsu Kaisen")
  end

  it "renders the poster as a decorative image" do
    render_card

    expect(page).to have_css("img[src='#{anime.poster_url(width: 500)}'][alt='']")
  end

  context "without a poster" do
    it "renders no image" do
      anime.update!(poster_path: nil)
      render_card

      expect(page).to have_no_css("img")
    end
  end

  it "tells the format and the year" do
    render_card

    expect(page).to have_css(".na-swipe-card__badge", text: "Série · 2020")
  end

  it "tells the number of episodes" do
    render_card

    expect(page).to have_css(".na-swipe-card__meta", exact_text: "24 épisodes")
  end

  it "uses the singular for a single episode" do
    anime.update!(number_of_episodes: 1)
    render_card

    expect(page).to have_css(".na-swipe-card__meta", exact_text: "1 épisode")
  end

  it "shows the first three genres only" do
    %w[Action Surnaturel Shōnen Comédie].each { |name| anime.genres << create(:genre, name: name) }
    render_card

    expect(page).to have_css("span.na-tag", count: 3)
    expect(page).to have_no_css("span.na-tag", text: "Comédie")
  end

  context "without kind nor release date" do
    let(:anime) { create(:title, :anilist, release_date: nil) }

    it "shows no badge" do
      render_card

      expect(page).to have_no_css(".na-swipe-card__badge")
    end
  end

  context "without episodes" do
    it "shows no metadata" do
      anime.update!(number_of_episodes: nil)
      render_card

      expect(page).to have_no_css(".na-swipe-card__meta")
    end
  end
end
