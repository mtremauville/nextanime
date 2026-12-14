require "rails_helper"

RSpec.describe "Styles of the swipe deck for accessibility", type: :system, js: true do
  include Warden::Test::Helpers

  let(:pass_button) { ".na-swipe-actions__button--pass" }
  let(:like_button) { ".na-swipe-actions__button--like" }
  let(:slot) { ".na-swipe-deck__slot" }

  before do
    create_list(:title, 2, :tmdb_movie, :with_poster)
    Warden.test_mode!
    login_as(create(:user), scope: :user)
    visit discover_path
  end

  after { Warden.test_reset! }

  def computed(selector, property)
    page.evaluate_script("getComputedStyle(document.querySelector(#{selector.to_json})).#{property}")
  end

  def prefer_reduced_motion
    page.driver.browser.execute_cdp(
      "Emulation.setEmulatedMedia",
      features: [ { name: "prefers-reduced-motion", value: "reduce" } ]
    )
  end

  def focus_with_keyboard(selector)
    page.execute_script("document.querySelector(#{selector.to_json}).focus()")
  end

  context "by default" do
    it "eases the buttons and the cards back into place" do
      expect(computed(like_button, "transitionDuration")).to eq("0.15s")
      expect(computed(slot, "transitionDuration")).to eq("0.2s")
    end
  end

  context "when the person asks for less motion" do
    before { prefer_reduced_motion }

    it "plays no transition on the buttons" do
      expect(computed(like_button, "transitionDuration")).to eq("0s")
      expect(computed(pass_button, "transitionDuration")).to eq("0s")
    end

    it "puts a card back without an animation" do
      expect(computed(slot, "transitionDuration")).to eq("0s")
    end
  end

  # The ring comes from the global rule `button:focus-visible` of application.bootstrap.scss.
  describe "the focus ring of the keyboard" do
    it "is a visible outline on the pass button" do
      focus_with_keyboard(pass_button)

      expect(computed(pass_button, "outlineStyle")).to eq("solid")
      expect(computed(pass_button, "outlineWidth")).to eq("2px")
    end

    it "is a visible outline on the like button" do
      focus_with_keyboard(like_button)

      expect(computed(like_button, "outlineStyle")).to eq("solid")
      expect(computed(like_button, "outlineWidth")).to eq("2px")
    end
  end
end
