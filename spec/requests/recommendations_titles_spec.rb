require "rails_helper"

RSpec.describe "Recommendations of films and series", type: :request do
  let(:user) { create(:user) }
  let(:profile) { user.create_taste_profile! }

  def page
    Capybara.string(response.body)
  end

  before { sign_in user }

  it "shows the TMDB poster of a recommended title" do
    liked = create(:title, :tmdb_movie)
    create(:title, :tmdb_movie, :with_poster)
    profile.record_swipe(liked, liked: true)

    get recommendations_path

    expect(page).to have_css("[data-role='recommendation'] img[src*='/poster.jpg']")
  end

  it "speaks of films and series when nothing is left to recommend" do
    profile.record_swipe(create(:title, :tmdb_movie), liked: true)
    profile.record_swipe(create(:title, :tmdb_movie), liked: false)

    get recommendations_path

    expect(page).to have_text("Il n'y a plus de film ni de série à te recommander")
    expect(page).to have_no_text("plus d'anime")
  end
end
