require "rails_helper"

RSpec.describe Organisms::SwipeDeckComponent, "announcements", type: :component do
  subject(:render_deck) { render_inline(described_class.new(animes: animes, completed: completed)) }

  let(:animes) { create_list(:title, 3, :tmdb_movie, :with_poster, release_date: Date.new(2020, 1, 1)) }
  let(:completed) { 0 }

  it "has a polite live region that is empty until a card is swiped" do
    render_deck

    expect(page).to have_css("[aria-live='polite'][aria-atomic='true'][data-swipe-deck-target='announcement']", text: "", visible: :all)
  end

  it "hides the live region from sight only" do
    render_deck

    expect(page).to have_css(".visually-hidden[data-swipe-deck-target='announcement']", visible: :all)
  end

  it "gives each card the announcement of its place in the deck" do
    render_deck

    animes.each_with_index do |anime, index|
      expect(page).to have_css("[data-announcement^='Titre #{index + 1} sur 3 : #{anime.display_title}']", visible: :all)
    end
  end

  it "adds the kind and the year to the announcement" do
    render_deck

    expect(page).to have_css("[data-announcement$='Film · 2020']", count: 3, visible: :all)
  end

  context "when some cards were swiped before the page loaded" do
    let(:completed) { 4 }

    it "counts the place in the whole session" do
      render_deck

      expect(page).to have_css("[data-announcement^='Titre 5 sur 7 : ']", visible: :all)
      expect(page).to have_css("[data-announcement^='Titre 7 sur 7 : ']", visible: :all)
    end
  end
end
