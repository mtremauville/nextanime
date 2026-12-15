require "rails_helper"

RSpec.describe "The wording of the watchlist page", type: :request do
  let(:member) { create(:user) }
  let(:html) { Capybara.string(response.body) }

  before { sign_in member }

  it "invites to add films and series when the watchlist is empty" do
    get watchlist_path

    expect(html).to have_text("Ajoute des films et des séries depuis le catalogue ou depuis tes recommandations.")
  end

  it "counts the listed titles" do
    create(:watchlist_entry, :watching, user: member, title: create(:title, :tmdb_movie))
    create(:watchlist_entry, user: member, title: create(:title, :tmdb_movie))

    get watchlist_path

    expect(html).to have_text("2 titres")
  end

  it "counts a single title in the singular" do
    create(:watchlist_entry, user: member, title: create(:title, :tmdb_movie))

    get watchlist_path

    expect(html).to have_text(/\b1 titre\b/)
    expect(html).to have_no_text("1 titres")
  end
end
