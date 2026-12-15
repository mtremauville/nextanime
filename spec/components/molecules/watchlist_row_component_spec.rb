require "rails_helper"

RSpec.describe Molecules::WatchlistRowComponent, type: :component do
  def render_row(status: "watching", progress: 14, episodes: 28, poster_path: nil)
    anime = create(:title, :tmdb_movie, kind: :tv, number_of_episodes: episodes, poster_path: poster_path)
    entry = create(:watchlist_entry, status: status, progress: progress, title: anime)
    render_inline(described_class.new(entry: entry))
    entry
  end

  it "links the title to the page of the anime" do
    entry = render_row

    expect(page).to have_link(entry.title.display_title, href: Rails.application.routes.url_helpers.title_path(entry.title))
  end

  it "sums the anime up under its title" do
    entry = render_row
    line = TitleSummary.new(entry.title).badge

    expect(line).to be_present
    expect(page).to have_css(".na-watch-row__meta", text: line)
  end

  it "shows a cyan status for what is still to watch" do
    render_row(status: "plan_to_watch", progress: 0)

    expect(page).to have_css(".na-tag.na-tag--cyan", text: "À voir")
  end

  it "shows a magenta status for what is being watched" do
    render_row

    expect(page).to have_css(".na-tag", text: "En cours")
    expect(page).to have_no_css(".na-tag--cyan, .na-tag--muted")
  end

  it "shows a muted status, and a muted bar, for what is done" do
    render_row(status: "completed", progress: 28)

    expect(page).to have_css(".na-tag.na-tag--muted", text: "Terminé")
    expect(page).to have_css(".na-meter__fill--muted")
  end

  it "shows the episodes watched out of the total, with the percentage" do
    render_row

    expect(page).to have_css(".na-watch-row__count", text: "ÉP. 14 / 28")
    expect(page).to have_css(".na-watch-row__count", text: "50%")
  end

  it "shows the progress as a bar" do
    render_row

    expect(page).to have_css("[role=progressbar][aria-valuenow='50']")
  end

  it "shows only the episodes watched when the total is unknown" do
    render_row(progress: 5, episodes: nil)

    expect(page).to have_css(".na-watch-row__count", text: "ÉP. 5")
    expect(page).to have_no_text("/")
    expect(page).to have_no_text("%")
    expect(page).to have_no_css("[role=progressbar]")
  end

  it "shows the poster of the title" do
    entry = render_row(poster_path: "/frieren.jpg")

    expect(page).to have_css("img.na-watch-row__image[src='#{entry.title.poster_url(width: described_class::POSTER_WIDTH)}']")
  end

  it "falls back to a coloured poster without a cover" do
    render_row

    expect(page).to have_css(".na-watch-row__poster.na-poster--violet")
    expect(page).to have_no_css("img")
  end

  it "shows what is put in its actions slot" do
    entry = create(:watchlist_entry, :watching, title: create(:title, :tmdb_movie, kind: :tv, number_of_episodes: 12))

    render_inline(described_class.new(entry: entry)) { |row| row.with_actions { "Mes boutons" } }

    expect(page).to have_css(".na-watch-row__actions", text: "Mes boutons")
  end

  it "has no actions area without an actions slot" do
    render_row

    expect(page).to have_no_css(".na-watch-row__actions")
  end

  describe "a film" do
    def render_film(status: "plan_to_watch", progress: 0)
      entry = create(:watchlist_entry, status: status, progress: progress, title: create(:title, :tmdb_movie))
      render_inline(described_class.new(entry: entry))
    end

    it "shows its status without any episode count" do
      render_film

      expect(page).to have_css(".na-tag", text: "À voir")
      expect(page).to have_no_css(".na-watch-row__count")
    end

    it "shows no progress bar, even once watched" do
      render_film(status: "completed", progress: 1)

      expect(page).to have_css(".na-tag", text: "Terminé")
      expect(page).to have_no_css("[role=progressbar]")
      expect(page).to have_no_text("ÉP.")
    end
  end

  describe "the platforms of the anime" do
    def render_with_platforms(platforms)
      entry = create(:watchlist_entry, title: create(:title, :tmdb_movie))
      render_inline(described_class.new(entry: entry, platforms: platforms))
    end

    it "shows the platform line in the main column" do
      render_with_platforms([ build_stubbed(:streaming_platform, name: "Crunchyroll") ])

      expect(page).to have_css(".na-watch-row__main .na-platform-line", text: "Crunchyroll")
    end

    it "shows no platform line when no platform is known" do
      render_with_platforms([])

      expect(page).to have_no_css(".na-platform-line")
    end

    it "shows no platform line when platforms are not given" do
      render_inline(described_class.new(entry: create(:watchlist_entry)))

      expect(page).to have_no_css(".na-platform-line")
    end
  end
end
