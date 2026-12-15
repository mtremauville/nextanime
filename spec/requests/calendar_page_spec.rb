require "rails_helper"

RSpec.describe "The calendar page", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:friday_noon) { Time.zone.local(2026, 10, 23, 12, 0) }
  let(:member) { create(:user) }
  let(:html) { Capybara.string(response.body) }

  before { sign_in member }

  def show_calendar(at: friday_noon)
    travel_to(at) { get calendar_path }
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

    expect(html).to have_text("Aucune sortie annoncée pour les 7 prochains jours")
    expect(html).to have_text("Les prochaines sorties apparaîtront ici")
    expect(html).to have_no_css("section[aria-label]")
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
