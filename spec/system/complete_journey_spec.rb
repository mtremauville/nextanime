require "rails_helper"

# The whole journey of a new visitor, from the first swipe to the watchlist, in one browser session.
# Each step is tested on its own elsewhere: this spec only checks that the steps work together.
RSpec.describe "The journey of a new visitor", type: :system, js: true do
  let(:email) { "journey@example.com" }
  let(:password) { "a-long-password-123" }
  let(:visible_slot) { ".na-swipe-deck__slot:not([hidden])" }
  let(:thriller) { create(:genre, name: "Thriller") }

  before do
    %w[One Two Three].each do |name|
      create(:title, title_romaji: "Journey #{name}", title_english: nil, genres: [ thriller ],
                     format: :tv, episodes: 12, cover_image_url: "https://img.test/cover.jpg")
    end
  end

  # The guard keeps "0 %" from matching inside "100 %".
  def have_percent(value)
    have_text(/(?<!\d)#{value} %/)
  end

  def open_the_deck_from_the_landing_page
    visit root_path
    within(".na-hero") { click_link "Commencer à swiper" }
    expect(page).to have_current_path(new_user_session_path)
  end

  # Stimulus loads each controller with its own request, after the page is shown: a click on a
  # button whose controller is not connected yet does nothing. The wait outlasts a slow CI.
  def stimulus_connected_script
    <<~JS.squish
      Array.from(document.querySelectorAll("[data-controller]")).every((element) =>
        element.dataset.controller.split(" ").filter(Boolean).every((identifier) =>
          window.Stimulus.getControllerForElementAndIdentifier(element, identifier)))
    JS
  end

  def wait_for_stimulus
    page.document.synchronize(5) do
      raise Capybara::ExpectationNotMet, "Stimulus controllers are not connected" unless page.evaluate_script(stimulus_connected_script)
    end
  end

  def swipe_once
    swiped_id = find(visible_slot)["data-title-id"].to_i
    wait_for_stimulus
    click_button "J'aime cet anime"
    expect(page).to have_percent(33)
    swiped_id
  end

  def sign_up
    visit new_user_registration_path
    fill_in "user[email]", with: email
    fill_in "user[password]", with: password
    fill_in "user[password_confirmation]", with: password
    check "user[privacy_policy]", allow_label_click: true
    click_button "Créer mon compte"
    expect(page).to have_current_path(discover_path)
  end

  def open_a_recommendation_other_than(swiped_id)
    visit recommendations_path
    expect(page).to have_css("[data-role='recommendation']", count: 2)

    anime = Title.where.not(id: swiped_id).order(:id).first
    within("[data-role='recommendation']", text: anime.display_title) { click_link anime.display_title }
    expect(page).to have_css("h1", text: anime.display_title)
    wait_for_stimulus
    anime
  end

  it "goes from a first swipe to a watched episode, then back to an empty watchlist" do
    open_the_deck_from_the_landing_page
    sign_up
    swiped_id = swipe_once
    title = open_a_recommendation_other_than(swiped_id).display_title

    click_button "+ Ajouter à ma watchlist"
    expect(page).to have_text("Ajouté à ta watchlist.")
    wait_for_stimulus
    click_link "Dans ma watchlist"
    expect(page).to have_css(".na-watch-row", text: title)
    wait_for_stimulus

    find("button[aria-label='Un épisode de plus pour #{title}']").click
    expect(page).to have_text(/ép\.\s*1\b/i)

    find("button[aria-label='Retirer #{title} de ta watchlist']").click
    within("dialog[open]") { click_button "Retirer" }
    expect(page).to have_text("#{title} a été retiré de ta watchlist.")
    expect(page).to have_text("Ta watchlist est vide")
  end
end
