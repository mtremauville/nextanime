require "rails_helper"

RSpec.describe "Choosing what to swipe", type: :system do
  include Warden::Test::Helpers

  let!(:movie) { create(:title, :tmdb_movie, :with_poster, kind: :movie) }
  let!(:series) { create(:title, :tmdb_movie, :with_poster, kind: :tv) }

  before do
    Warden.test_mode!
    login_as(create(:user), scope: :user)
    visit discover_path
  end

  def card_of(title) = "[data-title-id='#{title.id}']"

  it "starts with films and series" do
    expect(page).to have_css(card_of(movie), visible: :all)
    expect(page).to have_css(card_of(series), visible: :all)
  end

  it "keeps only films when the person chooses films" do
    click_link "Films", exact: true

    expect(page).to have_css(card_of(movie), visible: :all)
    expect(page).to have_no_css(card_of(series), visible: :all)
  end

  it "keeps only series when the person chooses series" do
    click_link "Séries"

    expect(page).to have_css(card_of(series), visible: :all)
    expect(page).to have_no_css(card_of(movie), visible: :all)
  end

  it "gives films and series back when the person chooses both" do
    click_link "Séries"
    click_link "Films et séries"

    expect(page).to have_css(card_of(movie), visible: :all)
    expect(page).to have_css(card_of(series), visible: :all)
  end
end
