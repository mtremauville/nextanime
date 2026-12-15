require "rails_helper"

RSpec.describe Organisms::CalendarDayComponent, type: :component do
  include ActiveSupport::Testing::TimeHelpers

  let(:friday) { Date.new(2026, 10, 23) }
  let(:saturday) { Date.new(2026, 10, 24) }

  def render_day(date: saturday, releases: [])
    day = ReleaseCalendar::Day.new(date: date, releases: releases)
    travel_to(Time.zone.local(2026, 10, 23, 12, 0)) { render_inline(described_class.new(day: day)) }
  end

  def release_of(name)
    ReleaseCalendar::Release.new(title: create(:title, :tmdb_movie, title: name), label: :theatrical, date: saturday)
  end

  it "names a day with its weekday and its number" do
    render_day

    expect(page.find("section")["aria-label"]).to eq("Samedi 24")
    expect(page).to have_css("section h2", text: "Samedi 24")
  end

  it "names today as such" do
    render_day(date: friday)

    expect(page.find("section")["aria-label"]).to eq("Aujourd'hui · vendredi 23")
    expect(page).to have_css("section.na-calendar-day--today h2", text: "Aujourd'hui · vendredi 23")
  end

  it "does not mark another day as today" do
    render_day

    expect(page).to have_no_css(".na-calendar-day--today")
  end

  it "can be reached with a link to its anchor" do
    render_day

    expect(page).to have_css("section#day-2026-10-24")
  end

  it "lists the titles that are released, in the order it is given them" do
    render_day(releases: [ release_of("Early"), release_of("Late") ])

    expect(page.all("li.na-airing .na-airing__title").map(&:text)).to eq(%w[Early Late])
  end

  it "says when nothing is released" do
    render_day

    expect(page).to have_text("Aucune sortie ce jour-là")
    expect(page).to have_no_css("ul")
  end

  it "gives the weekday and the date of a day in their own elements" do
    render_day

    expect(page).to have_css("section h2 .na-calendar-day__name", text: "Samedi")
    expect(page).to have_css("section h2 .na-calendar-day__date", text: "24 oct.")
  end

  it "marks today in its own element, before the weekday" do
    render_day(date: friday)

    expect(page).to have_css("section h2 .na-calendar-day__today-mark", text: "Aujourd'hui ·")
    expect(page).to have_css("section h2 .na-calendar-day__name", text: "vendredi")
  end

  it "does not add that mark to another day" do
    render_day

    expect(page).to have_no_css(".na-calendar-day__today-mark")
  end

  describe "the titles that are in the watchlist" do
    def render_with_watchlist(releases, watched_title_ids)
      day = ReleaseCalendar::Day.new(date: saturday, releases: releases)
      render_inline(described_class.new(day: day, watched_title_ids: watched_title_ids))
    end

    it "marks only the cards of the titles of the watchlist" do
      early = release_of("Early")
      late = release_of("Late")

      render_with_watchlist([ early, late ], [ early.title.id ])

      expect(page).to have_css("li.na-airing--in-watchlist", count: 1)
      expect(page.find("li.na-airing--in-watchlist .na-airing__title").text).to eq("Early")
    end

    it "marks nothing without a watchlist" do
      render_day(releases: [ release_of("Early") ])

      expect(page).to have_no_css(".na-airing--in-watchlist")
    end
  end
end
