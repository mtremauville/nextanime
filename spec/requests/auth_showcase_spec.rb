require "rails_helper"

RSpec.describe "Showcase of the authentication pages", type: :request do
  let(:document) { Capybara.string(response.body) }

  %i[new_user_session_path new_user_registration_path new_user_password_path].each do |route|
    it "shows the posters of the titles on the posters of #{route}" do
      perfect_blue = create(:title, :tmdb_movie, kind: :movie, tmdb_id: 10_494, poster_path: "/perfect-blue.jpg")

      get public_send(route)

      expect(document).to have_css(".na-showcase img.na-showcase-poster__image[src='#{perfect_blue.poster_url}']")
    end
  end

  it "keeps the gradients when the anime are not in the database" do
    get new_user_session_path

    expect(document).to have_css(".na-showcase .na-showcase-poster", count: 3)
    expect(document).to have_no_css(".na-showcase img")
  end
end
