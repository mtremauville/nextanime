require "rails_helper"

RSpec.describe Organisms::TasteProfileCardComponent, "wording", type: :component do
  subject(:render_card) do
    render_inline(described_class.new(genres: genres, tags: tags, swipes_count: swipes_count,
                                      swipe_href: "/decouvrir", reset_href: "/profil/reset"))
  end

  let(:genres) { [ [ "Thriller", 0.8 ] ] }
  let(:tags) { [ [ "Dystopie", 0.5 ] ] }
  let(:swipes_count) { 3 }

  it "calls the keywords of TMDB keywords, not tags" do
    render_card

    expect(page).to have_css("h3", text: "Mots-clés les plus marqués")
  end

  it "keeps the sentence of the confirmation spaced as written" do
    render_card

    expect(page).to have_text("Ta watchlist et ton compte ne changent pas.")
  end

  context "without any taste yet" do
    let(:genres) { [] }
    let(:tags) { [] }
    let(:swipes_count) { 0 }

    it "asks for titles, not for anime" do
      render_card

      expect(page).to have_text("Swipe quelques titres pour que ton profil de goûts se dessine.")
    end
  end
end
