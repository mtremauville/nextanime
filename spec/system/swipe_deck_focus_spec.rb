require "rails_helper"

RSpec.describe "Focus at the end of the deck", type: :system, js: true do
  include Warden::Test::Helpers

  before do
    create_list(:title, 2, :tmdb_movie, :with_poster)
    Warden.test_mode!
    login_as(create(:user), scope: :user)
    visit discover_path
  end

  after { Warden.test_reset! }

  it "moves the focus to the title of the end of the deck after the last swipe" do
    click_button "J'aime ce titre"
    click_button "Passer ce titre"

    expect(page).to have_css("h2.na-swipe-deck__finished-title:focus")
  end
end
