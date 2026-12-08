require "rails_helper"

RSpec.describe Organisms::CatalogueGridComponent, type: :component do
  it "is the list a turbo stream adds the next anime to" do
    render_inline(described_class.new(animes: []))

    expect(page).to have_css("ul##{described_class::DOM_ID}")
  end

  it "holds the items of the anime it is given" do
    animes = [ create(:title, :tmdb_movie, title: "Monster"), create(:title, :tmdb_movie, title: "Frieren") ]

    render_inline(described_class.new(animes: animes))

    expect(page).to have_css("ul##{described_class::DOM_ID} li[data-role='catalogue-item']", count: 2)
  end

  it "passes the scorer to the items" do
    scorer = instance_double(MatchScorer, percentage: 91)

    render_inline(described_class.new(animes: [ create(:title, :tmdb_movie) ], scorer: scorer))

    expect(page).to have_css(".na-badge-match [aria-hidden='true']", text: "91%")
  end

  describe "the anime of the watchlist" do
    it "hands the ids to its cards" do
      monster = create(:title, :tmdb_movie, title: "Monster")

      render_inline(described_class.new(animes: [ monster ], listed_ids: Set.new([ monster.id ])))

      expect(page).to have_css("#catalogue-grid .na-poster-card__listed", count: 1)
    end
  end
  describe "the platforms of the anime" do
    let(:monster) { create(:title, :tmdb_movie, title: "Monster") }
    let(:netflix) { create(:streaming_platform, name: "Netflix", slug: "netflix") }

    it "passes the platforms of each anime to its card" do
      render_inline(described_class.new(animes: [ monster ], platforms_by_title: { monster.id => [ netflix ] }))

      expect(page).to have_css("#catalogue-grid .na-platform-badges", text: "Netflix")
    end

    it "shows no platform when the platforms are not given" do
      render_inline(described_class.new(animes: [ monster ]))

      expect(page).to have_no_css(".na-platform-badges")
    end
  end
end
