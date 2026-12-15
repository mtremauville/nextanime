require "rails_helper"

RSpec.describe Molecules::ReleaseItemComponent, type: :component do
  let(:title) { create(:title, :tmdb_movie, title: "Frieren", release_date: Date.new(2026, 10, 23), poster_path: "/frieren.jpg") }
  let(:release) { ReleaseCalendar::Release.new(title: title, label: :theatrical, date: Date.new(2026, 10, 23)) }

  def render_item(item = release, **options) = render_inline(described_class.new(release: item, **options))

  it "links the title to its page" do
    render_item

    expect(page).to have_link("Frieren", href: "/anime/#{title.id}")
  end

  it "tells what kind of title it is" do
    render_item

    expect(page).to have_css("p.na-airing__meta", text: "Film · 2026")
  end

  {
    theatrical: "En salles",
    theatrical_limited: "En salles (sortie limitée)",
    digital: "En streaming",
    series_premiere: "Nouvelle série",
    next_episode: "Prochain épisode"
  }.each do |label, text|
    it "says '#{text}' for a #{label} release" do
      render_item(ReleaseCalendar::Release.new(title: title, label: label, date: Date.new(2026, 10, 23)))

      expect(page).to have_css("p.na-airing__type", text: text)
    end
  end

  it "shows the poster, which is only decoration next to the title" do
    render_item

    poster_url = title.poster_url(width: described_class::POSTER_WIDTH)
    expect(page).to have_css("img.na-airing__poster[src='#{poster_url}'][alt=''][loading='lazy']")
  end

  it "shows a colored block when the title has no poster" do
    no_poster = create(:title, :tmdb_movie)

    render_item(ReleaseCalendar::Release.new(title: no_poster, label: :theatrical, date: Date.new(2026, 10, 23)))

    expect(page).to have_no_css("img")
    expect(page).to have_css("div.na-airing__poster.na-poster--violet")
  end

  describe "when the title is in the watchlist" do
    it "says so and marks the card" do
      render_item(in_watchlist: true)

      expect(page).to have_css("li.na-airing.na-airing--in-watchlist")
      expect(page).to have_css("li .na-airing__watchlist", text: "Dans ma watchlist")
    end

    it "is not marked by default" do
      render_item

      expect(page).to have_no_css(".na-airing--in-watchlist")
      expect(page).to have_no_css(".na-airing__watchlist")
    end
  end
end
