require "rails_helper"

RSpec.describe "Announcing the card to a screen reader", type: :system, js: true do
  include Warden::Test::Helpers

  let(:live_region) { "[data-swipe-deck-target='announcement']" }

  before do
    create_list(:title, 3, :tmdb_movie, :with_poster)
    Warden.test_mode!
    login_as(create(:user), scope: :user)
    visit discover_path
  end

  after { Warden.test_reset! }

  it "says nothing before the first swipe" do
    expect(page).to have_css(live_region, text: "", visible: :all)
  end

  it "announces the next card after a like" do
    click_button "J'aime ce titre"

    expect(page).to have_css(live_region, text: "Titre 2 sur 3", visible: :all)
  end

  it "announces the next card after a pass" do
    click_button "Passer ce titre"

    expect(page).to have_css(live_region, text: "Titre 2 sur 3", visible: :all)
  end

  it "announces the next card after an arrow key" do
    find("body").send_keys(:arrow_right)

    expect(page).to have_css(live_region, text: "Titre 2 sur 3", visible: :all)
  end
end
