require "rails_helper"

RSpec.describe "The calendar page", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:friday_noon) { Time.zone.local(2026, 10, 23, 12, 0) }
  let(:member) { create(:user) }
  let(:html) { Capybara.string(response.body) }

  before { sign_in member }

  def show_calendar(at: friday_noon, params: {})
    travel_to(at) { get calendar_path, params: params }
  end

  def film_released(name, day, country: "FR", type: "theatrical")
    create(:title, :tmdb_movie, title: name).tap do |film|
      TitleRelease.create!(title: film, country_code: country, release_type: type, release_date: Date.new(2026, 10, day))
    end
  end

  describe "for a visitor" do
    before { sign_out member }

    it "sends the visitor to the sign in page" do
      show_calendar

      expect(response).to redirect_to(new_user_session_path)
    end

    it "brings the visitor back to the calendar after signing in" do
      show_calendar

      post user_session_path, params: { user: { email: member.email, password: member.password } }

      expect(response).to redirect_to(calendar_path)
    end
  end

  it "shows the page to a member" do
    show_calendar

    expect(response).to have_http_status(:ok)
  end

  it "titles the page and names the seven days it looks at" do
    show_calendar

    expect(html).to have_css("h1", text: "Les sorties")
    expect(html).to have_text("Du 23 au 29 octobre")
  end

  it "names both months when the seven days run over two of them" do
    show_calendar(at: Time.zone.local(2026, 10, 28, 12, 0))

    expect(html).to have_text("Du 28 octobre au 3 novembre")
  end

  it "gives each of the seven days a section, today first" do
    film_released("Glitch Samurai", 25)

    show_calendar

    expect(html).to have_css("section[aria-label]", count: 7)
    expect(html.all("section[aria-label]").first(2).map { |section| section["aria-label"] })
      .to eq([ "Aujourd'hui · vendredi 23", "Samedi 24" ])
  end

  it "lists a film under the day it is released, with the kind of release" do
    film = film_released("Glitch Samurai", 23)

    show_calendar

    friday = html.find("section[aria-label='Aujourd\\'hui · vendredi 23']")
    expect(friday).to have_link("Glitch Samurai", href: title_path(film))
    expect(friday).to have_text("En salles")
  end

  it "lists a series under the day of its first broadcast" do
    create(:title, :tmdb_movie, kind: :tv, title: "Neon Requiem", release_date: Date.new(2026, 10, 24))

    show_calendar

    saturday = html.find("section[aria-label='Samedi 24']")
    expect(saturday).to have_link("Neon Requiem")
    expect(saturday).to have_text("Nouvelle série")
  end

  it "shows the releases of the country that was chosen" do
    film_released("Swiss Premiere", 23, country: "CH")
    patch country_path, params: { country: "CH" }

    show_calendar

    expect(html).to have_link("Swiss Premiere")
  end

  it "leaves out the releases of another country" do
    film_released("Swiss Premiere", 23, country: "CH")

    show_calendar

    expect(html).to have_no_link("Swiss Premiere")
  end

  it "says when nothing is released on a day" do
    film_released("Glitch Samurai", 23)

    show_calendar

    expect(html.find("section[aria-label='Samedi 24']")).to have_text("Aucune sortie ce jour-là")
  end

  it "says when nothing is released in the seven days" do
    show_calendar

    expect(html).to have_text("Aucune sortie sur cette période")
    expect(html).to have_text("Les prochaines sorties apparaîtront ici")
    expect(html).to have_no_css("section[aria-label]")
  end

  describe "the period" do
    it "offers the dates of the period that is shown" do
      show_calendar

      expect(html).to have_field("Du", with: "2026-10-23")
      expect(html).to have_field("Au", with: "2026-10-29")
    end

    it "shows the period that is asked for, from the address" do
      film_released("Neon Requiem", 31)

      show_calendar(params: { from: "2026-10-30", to: "2026-11-06" })

      expect(html).to have_css("section[aria-label]", count: 8)
      expect(html).to have_text("Du 30 octobre au 6 novembre")
      expect(html).to have_field("Du", with: "2026-10-30")
    end

    it "shows the releases of a past period" do
      film = film_released("Old Classic", 5)

      show_calendar(params: { from: "2026-10-01", to: "2026-10-10" })

      expect(html).to have_link("Old Classic", href: title_path(film))
    end

    it "explains a last day before the first one and shows the default period" do
      film_released("Glitch Samurai", 25)

      show_calendar(params: { from: "2026-10-30", to: "2026-10-25" })

      expect(html).to have_css("[role='alert']", text: "La date de fin doit être")
      expect(html).to have_css("section[aria-label]", count: 7)
    end

    it "asks to shorten a period of more than 92 days" do
      show_calendar(params: { from: "2026-01-01", to: "2026-12-31" })

      expect(html).to have_css("[role='alert']", text: "ne peut pas dépasser 92 jours")
    end

    it "does not break on parameters that are not dates" do
      show_calendar(params: { from: [ "x" ], to: { a: "b" } })

      expect(response).to have_http_status(:ok)
      expect(html).to have_css("[role='alert']", text: "Une des dates n'est pas valide")
    end

    it "offers the day chips for a short period" do
      film_released("Glitch Samurai", 25)

      show_calendar

      expect(html).to have_css("nav[aria-label='Choisir un jour']")
    end

    it "leaves out the day chips for a long period" do
      film_released("Old Classic", 5)

      show_calendar(params: { from: "2026-10-01", to: "2026-12-01" })

      expect(html).to have_no_css("nav[aria-label='Choisir un jour']")
    end
  end

  describe "the kind" do
    before do
      film_released("Glitch Samurai", 23)
      create(:title, :tmdb_movie, kind: :tv, title: "Neon Requiem", release_date: Date.new(2026, 10, 24))
    end

    it "offers all the releases, the films and the series, everything being shown at first" do
      show_calendar

      expect(html).to have_css("[role='group'][aria-label='Filtrer par type'] a[aria-current='true']", text: "Tous")
      expect(html).to have_link("Films", href: calendar_path(kind: "movies"))
      expect(html).to have_link("Séries", href: calendar_path(kind: "series"))
      expect(html).to have_link("Glitch Samurai")
      expect(html).to have_link("Neon Requiem")
    end

    it "keeps only the films with kind=movies" do
      show_calendar(params: { kind: "movies" })

      expect(html).to have_link("Glitch Samurai")
      expect(html).to have_no_link("Neon Requiem")
      expect(html).to have_css("a[aria-current='true']", text: "Films")
    end

    it "keeps only the series with kind=series" do
      show_calendar(params: { kind: "series" })

      expect(html).to have_link("Neon Requiem")
      expect(html).to have_no_link("Glitch Samurai")
      expect(html).to have_css("a[aria-current='true']", text: "Séries")
    end

    it "shows everything for an unknown kind" do
      show_calendar(params: { kind: "whatever" })

      expect(html).to have_link("Glitch Samurai")
      expect(html).to have_link("Neon Requiem")
    end

    it "counts the releases that are shown" do
      show_calendar
      expect(html).to have_text("2 sorties")
    end

    it "counts a single release in the singular" do
      show_calendar(params: { kind: "movies" })

      expect(html).to have_text(/1 sortie(?!s)/)
    end

    it "keeps the period that was asked for in the links of the filter" do
      show_calendar(params: { from: "2026-10-23", to: "2026-10-30" })

      expect(html).to have_link("Films", href: calendar_path(from: "2026-10-23", kind: "movies", to: "2026-10-30"))
    end

    it "keeps the kind that was chosen when the period changes" do
      show_calendar(params: { kind: "movies" })

      expect(html).to have_css("input[type='hidden'][name='kind'][value='movies']", visible: :all)
    end

    it "keeps the filter when nothing matches" do
      show_calendar(params: { kind: "series", from: "2026-10-01", to: "2026-10-05" })

      expect(html).to have_text("Aucune sortie sur cette période")
      expect(html).to have_link("Tous")
    end
  end

  describe "the watchlist of the member" do
    let!(:watched) { film_released("Glitch Samurai", 23) }

    before { film_released("Neon Requiem", 24) }

    it "marks the released titles that are in the watchlist of the member" do
      member.watchlist_entries.create!(title: watched)

      show_calendar

      expect(html).to have_css("li.na-airing--in-watchlist", count: 1)
      expect(html.find("li.na-airing--in-watchlist")).to have_text("Glitch Samurai")
    end

    it "explains the mark in the legend" do
      show_calendar

      expect(html).to have_css(".na-calendar-legend__item", text: "Dans ma watchlist")
    end

    it "does not mark the titles that are in the watchlist of another member" do
      create(:user).watchlist_entries.create!(title: watched)

      show_calendar

      expect(html).to have_no_css(".na-airing--in-watchlist")
    end

    it "explains today in the legend" do
      show_calendar

      expect(html).to have_css(".na-calendar-legend__item", text: "Aujourd'hui")
    end
  end
end
