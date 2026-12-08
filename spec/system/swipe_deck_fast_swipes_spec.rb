require "rails_helper"

RSpec.describe "Swiping very fast as a member", type: :system, js: true do
  include Warden::Test::Helpers

  before do
    create_list(:title, 3, cover_image_url: "https://img.test/cover.jpg")
    Warden.test_mode!
    login_as(create(:user), scope: :user)
    visit discover_path
  end

  after { Warden.test_reset! }

  def wait_for_swipes(count)
    Timeout.timeout(Capybara.default_max_wait_time) { sleep 0.05 until Swipe.count == count }
  end

  it "keeps every swipe on one taste profile when the likes follow each other without a pause" do
    like = find_button("J'aime cet anime")

    page.execute_script("for (let i = 0; i < 2; i++) arguments[0].click()", like)
    wait_for_swipes(2)

    expect(TasteProfile.count).to eq(1)
    expect(TasteProfile.first.swipes.count).to eq(2)
  end
end
