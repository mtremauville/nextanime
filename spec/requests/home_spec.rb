require "rails_helper"

RSpec.describe "Home", type: :request do
  let(:document) { Capybara.string(response.body) }

  describe "GET /" do
    context "for a visitor" do
      before { get root_path }

      it "succeeds" do
        expect(response).to have_http_status(:ok)
      end

      it "shows the promise of the app" do
        expect(document).to have_css("h1", text: "Ton prochain anime se cache dans tes goûts.")
      end
    end

    context "for a visitor, in the hero" do
      before { get root_path }

      it "invites to start the discovery without an account" do
        expect(document.find(".na-hero")).to have_link("Commencer à swiper", href: discover_path)
      end

      it "links to the catalogue, not to the pages for members" do
        expect(document.find(".na-hero")).to have_link("Parcourir le catalogue", href: catalogue_path)
        expect(document).to have_no_link(href: calendar_path)
        expect(document).to have_no_link(href: recommendations_path)
      end

      it "says that the app is free" do
        expect(document).to have_text("Gratuit · quelques minutes pour cerner tes goûts")
      end
    end

    context "for a visitor, further down the page" do
      before { get root_path }

      it "explains how the app works" do
        expect(document).to have_css("h2", text: "De tes goûts à tes découvertes")
      end

      it "gives the three steps" do
        expect(document).to have_css("ol.na-steps > li", count: 3)
      end

      it "shows an example of recommendation" do
        expect(document).to have_css("section.na-example ul.na-example__recos > li", count: 2)
      end

      it "says that this recommendation is only an example" do
        expect(document).to have_css("section.na-example .na-tag", text: "Exemple")
      end

      it "lists the three features of the app" do
        expect(document).to have_css("ul.na-features > li", count: 3)
      end

      it "ends with a way to start swiping without an account" do
        expect(document).to have_link("Commencer à swiper", href: discover_path)
      end
    end

    context "for a visitor, in the metadata of the page" do
      before { get root_path }

      it "describes the promise of the app" do
        expect(document).to have_css("meta[name='description'][content^='Swipe tes références, NextAnime cerne ta vibe']", visible: :all)
      end

      it "shares the image of the site" do
        expect(document).to have_css("meta[property='og:image'][content$='/og-image.png']", visible: :all)
      end
    end

    context "for a visitor, with the titles of the page in the database" do
      let!(:perfect_blue) { create(:title, :tmdb_movie, kind: :movie, tmdb_id: 10_494, poster_path: "/perfect-blue.jpg") }
      let!(:death_note) { create(:title, :tmdb_movie, kind: :tv, tmdb_id: 13_916, poster_path: "/death-note.jpg") }

      before { get root_path }

      it "shows their posters on the posters of the hero" do
        expect(document).to have_css(".na-hero__showcase img[src='#{perfect_blue.poster_url}']")
      end

      it "shows the poster of the title that the visitor likes, in the example" do
        expect(document).to have_css(".na-example__liked-poster img[src='#{death_note.poster_url}']")
      end

      it "shows the poster of a recommendation, in the example" do
        expect(document).to have_css(".na-example-reco__poster img[src='#{perfect_blue.poster_url}']")
      end
    end

    context "for a signed in user" do
      before { sign_in create(:user) }

      it "sends the user to the swipe deck" do
        get root_path

        expect(response).to redirect_to(discover_path)
      end
    end
  end
end
