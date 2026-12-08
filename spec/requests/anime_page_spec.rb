require "rails_helper"

RSpec.describe "Title page", type: :request do
  let(:thriller) { create(:genre, name: "Thriller") }
  let(:overview) { "Dr Tenma saves a boy.<br><i>Dark.</i>" }
  let(:anime) do
    create(:title, :tmdb_movie, title: "Monster", kind: "tv", overview: overview,
                   number_of_seasons: 1, number_of_episodes: 74, genres: [ thriller ])
  end
  let(:document) { Capybara.string(response.body) }

  describe "GET /anime/:id" do
    it "shows the anime to a visitor" do
      get title_path(anime)

      expect(response).to have_http_status(:ok)
      expect(document).to have_css("h1", text: "Monster")
    end

    it "keeps the line breaks and the italics of the synopsis" do
      get title_path(anime)

      expect(document).to have_css(".na-anime-page__synopsis i", text: "Dark.")
      expect(document).to have_css(".na-anime-page__synopsis br")
    end

    context "with a synopsis that carries more than simple formatting" do
      let(:overview) { "Safe <img src=x onerror=boom()> text<script>boom()</script>" }

      it "drops it" do
        get title_path(anime)

        expect(document).to have_text("Safe")
        expect(document).to have_no_css(".na-anime-page__synopsis img, .na-anime-page__synopsis script")
        expect(response.body).not_to include("onerror")
      end
    end

    it "lists the keywords of the anime" do
      create(:title_keyword, title: anime, keyword: create(:keyword, name: "Démons"))

      get title_path(anime)

      expect(document).to have_css(".na-keywords li[data-role='keyword']", text: "Démons")
    end

    it "leaves out the keywords when the anime has none" do
      get title_path(anime)

      expect(document).to have_no_css(".na-keywords")
    end

    it "lists the information about the anime" do
      get title_path(anime)

      expect(document).to have_css(".na-info-card dd", text: "74")
    end

    it "links a visitor back to the catalogue, the recommendations being for members" do
      get title_path(anime)

      expect(document).to have_link("← Retour au catalogue", href: catalogue_path)
      expect(document).to have_no_css("a.na-anime-page__back[href='#{recommendations_path}']")
    end

    it "links a member back to the recommendations" do
      sign_in create(:user)

      get title_path(anime)

      expect(document).to have_link("← Retour aux recommandations", href: recommendations_path)
    end

    it "answers not found for an unknown anime" do
      get title_path(0)

      expect(response).to have_http_status(:not_found)
    end

    it "does not create a taste profile just to look" do
      expect { get title_path(anime) }.not_to change(TasteProfile, :count)
    end

    context "without a taste profile" do
      it "shows no match" do
        get title_path(anime)

        expect(document).to have_no_css(".na-match-panel")
      end
    end

    context "with passes only" do
      it "shows no match" do
        user = create(:user)
        sign_in user
        user.create_taste_profile!.record_swipe(create(:title), liked: false)

        get title_path(anime)

        expect(document).to have_no_css(".na-match-panel")
      end
    end

    context "with likes" do
      before do
        user = create(:user)
        sign_in user
        user.create_taste_profile!.record_swipe(create(:title, genres: [ thriller ]), liked: true)
      end

      it "shows how well the anime matches the taste" do
        get title_path(anime)

        expect(document).to have_css(".na-match-panel__percent", text: /\d+%/)
      end

      it "says why it matches" do
        get title_path(anime)

        expect(document).to have_css(".na-match-panel__text", text: "Parce que tu aimes Thriller.")
      end
    end
  end

  describe "GET /anime/:id facts of a film or of a series" do
    context "with a film" do
      let(:film) do
        create(
          :title, :tmdb_movie, title: "Dune", overview: "Paul Atreides faces his destiny.",
          release_date: Date.new(2021, 9, 15), runtime: 155, status: "Released", vote_average: 7.8,
          vote_count: 9000, poster_path: "/dune.jpg", genres: [ thriller ]
        )
      end

      before { get title_path(film) }

      it "shows its poster, its synopsis and its genres" do
        expect(document).to have_css("img.na-anime-hero__cover[src='https://image.tmdb.org/t/p/w500/dune.jpg']")
        expect(document).to have_css(".na-anime-page__synopsis", text: "Paul Atreides faces his destiny.")
        expect(document).to have_css("span.na-tag", text: "Thriller")
      end

      it "shows its duration under the title" do
        expect(document).to have_css(".na-anime-hero__meta", text: "2 h 35")
      end

      it "gives its release date and its rating in the information card" do
        expect(document).to have_css(".na-info-card dd", text: "15 septembre 2021")
        expect(document).to have_css(".na-info-card dd", text: "7,8 / 10")
      end
    end

    context "with a series that is still running" do
      let(:next_broadcast) { Date.current + 7 }
      let(:series) do
        create(
          :title, :tmdb_movie, title: "Frieren", kind: "tv", status: "Returning Series",
          number_of_seasons: 2, number_of_episodes: 28, next_air_date: next_broadcast
        )
      end

      before { get title_path(series) }

      it "shows its seasons and its episodes under the title and its status in the information card" do
        expect(document).to have_css(".na-anime-hero__meta", text: "2 saisons · 28 épisodes")
        expect(document).to have_css(".na-info-card dd", text: "En cours")
      end

      it "announces its next broadcast" do
        expect(document).to have_css(".na-info-card", text: "Prochaine diffusion")
        expect(document).to have_css(".na-info-card dd", text: I18n.l(next_broadcast, format: :title))
      end
    end

    context "with a series that is over" do
      it "announces no next broadcast" do
        get title_path(create(:title, :tmdb_movie, kind: "tv", status: "Ended", number_of_seasons: 1, number_of_episodes: 10))

        expect(document).to have_css(".na-info-card dd", text: "Terminé")
        expect(document).to have_no_css(".na-info-card", text: "Prochaine diffusion")
      end
    end

    context "with a title that nobody has voted for" do
      it "shows no rating" do
        get title_path(create(:title, :tmdb_movie, vote_average: 0.0, vote_count: 0))

        expect(document).to have_no_css(".na-info-card", text: "Note TMDB")
      end
    end
  end

  describe "the watchlist on the page of an anime" do
    context "with a visitor" do
      it "invites them to create an account and offers no addition" do
        get title_path(anime)

        expect(document).to have_link("Créer un compte pour ajouter à ma watchlist", href: new_user_registration_path)
        expect(document).to have_no_css("form[action='#{title_watchlist_entry_path(anime)}']")
      end
    end

    context "with a member" do
      let(:member) { create(:user) }

      before { sign_in member }

      it "offers to add an anime that is not in their list" do
        get title_path(anime)

        expect(document).to have_css("form[action='#{title_watchlist_entry_path(anime)}'] button", text: "+ Ajouter à ma watchlist")
      end

      it "says an anime of their list is in it" do
        create(:watchlist_entry, user: member, title: anime)

        get title_path(anime)

        expect(document).to have_link("Dans ma watchlist", href: watchlist_path)
        expect(document).to have_no_button("+ Ajouter à ma watchlist")
      end

      it "does not count the watchlist of someone else" do
        create(:watchlist_entry, user: create(:user), title: anime)

        get title_path(anime)

        expect(document).to have_button("+ Ajouter à ma watchlist")
      end
    end
  end
  describe "GET /anime/:id where to watch" do
    let(:crunchyroll) { create(:streaming_platform, name: "Crunchyroll", slug: "crunchyroll") }
    let(:watch_page) { "https://www.themoviedb.org/tv/1/watch?locale=FR" }

    context "when the title was enriched" do
      before { anime.update!(enriched_at: Time.current, watch_links: { "FR" => watch_page }) }

      it "shows the platforms that offer it in France, linked to the search of their title, with the watch page of TMDB in the credit" do
        create(:streaming_availability, title: anime, streaming_platform: crunchyroll, country_code: "FR")

        get title_path(anime)

        expect(document).to have_css(".na-where-to-watch__country", text: "France")
        expect(document).to have_css(".na-platform-row__name", text: "Crunchyroll")
        expect(document).to have_css("a.na-platform-row[href^='https://www.crunchyroll.com/search?q=']")
        expect(document).to have_css(".na-where-to-watch__credit a[href='#{watch_page}']")
      end

      it "does not show the offers of another country" do
        create(:streaming_availability, title: anime, streaming_platform: crunchyroll, country_code: "BE")

        get title_path(anime)

        expect(document).to have_no_css(".na-platform-row")
        expect(document).to have_css(".na-where-to-watch__empty-title", text: "Pas encore disponible en France")
      end

      it "shows one row for a platform that has several offers" do
        create(:streaming_availability, title: anime, streaming_platform: crunchyroll, country_code: "FR", offer_type: :flatrate)
        create(:streaming_availability, title: anime, streaming_platform: crunchyroll, country_code: "FR", offer_type: :ads)

        get title_path(anime)

        expect(document).to have_css(".na-platform-row", count: 1)
        expect(document).to have_css(".na-platform-row__offer", text: "Abonnement · Gratuit avec publicité")
      end

      it "shows the rental and the purchase of a platform on one row" do
        apple = create(:streaming_platform, name: "Apple TV", slug: "apple-tv")
        create(:streaming_availability, title: anime, streaming_platform: apple, country_code: "FR", offer_type: :rent)
        create(:streaming_availability, title: anime, streaming_platform: apple, country_code: "FR", offer_type: :buy)

        get title_path(anime)

        expect(document).to have_css(".na-platform-row", count: 1)
        expect(document).to have_css(".na-platform-row__name", text: "Apple TV")
        expect(document).to have_css(".na-platform-row__offer", text: "Location · Achat")
      end

      it "does not say the title is unavailable when it can only be rented" do
        create(:streaming_availability, title: anime, streaming_platform: crunchyroll, country_code: "FR", offer_type: :rent)

        get title_path(anime)

        expect(document).to have_no_css(".na-where-to-watch__empty")
        expect(document).to have_css(".na-platform-row__offer", text: "Location")
      end

      it "shows the block above the information card" do
        get title_path(anime)

        expect(document).to have_css(".na-anime-page__side > .na-where-to-watch + .na-info-card")
      end
    end

    context "when another country was chosen" do
      before do
        anime.update!(enriched_at: Time.current)
        create(:streaming_availability, title: anime, streaming_platform: crunchyroll, country_code: "BE")
      end

      it "shows the offers of the country that a visitor chose" do
        patch country_path, params: { country: "BE" }

        get title_path(anime)

        expect(document).to have_css(".na-where-to-watch__country", text: "Belgique")
        expect(document).to have_css(".na-platform-row__name", text: "Crunchyroll")
      end

      it "shows the offers of the country of a member, whatever the cookie says" do
        patch country_path, params: { country: "CH" }
        sign_in create(:user, country: "BE")

        get title_path(anime)

        expect(document).to have_css(".na-where-to-watch__country", text: "Belgique")
      end

      it "falls back to France when the cookie holds a country that is not supported" do
        cookies[:country] = "JP"

        get title_path(anime)

        expect(document).to have_css(".na-where-to-watch__country", text: "France")
        expect(document).to have_no_css(".na-platform-row")
      end
    end

    it "hides the block when the title was never enriched" do
      get title_path(anime)

      expect(document).to have_no_css(".na-where-to-watch")
    end
  end
end
