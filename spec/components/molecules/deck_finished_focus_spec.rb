require "rails_helper"

RSpec.describe Molecules::DeckFinishedComponent, "focus", type: :component do
  it "leaves the focus alone by default, as when the page loads on a finished deck" do
    render_inline(described_class.new)

    expect(page).not_to have_css("h2[data-controller]")
  end

  it "takes the focus on its title when it replaces the deck" do
    render_inline(described_class.new(focus_on_render: true))

    expect(page).to have_css("h2.na-swipe-deck__finished-title[tabindex='-1'][data-controller='focus-on-connect']")
  end
end
