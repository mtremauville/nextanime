require "rails_helper"

RSpec.describe Molecules::SwipeActionsComponent, "keyboard hint", type: :component do
  before { render_inline(described_class.new) }

  it "keeps the arrows as a visual hint only" do
    expect(page).to have_css(".na-swipe-actions__hint [aria-hidden='true']", text: "← Passer · J'aime →")
  end

  it "says in words which arrow does what" do
    expect(page).to have_css(
      ".na-swipe-actions__hint .visually-hidden",
      text: "Flèche gauche pour passer, flèche droite pour aimer",
      visible: :all
    )
  end
end
