require "rails_helper"

RSpec.describe Organisms::CatalogueItemsComponent, type: :component do
  let(:monster) { create(:title, :tmdb_movie, title: "Monster", poster_path: "/monster.jpg") }
  let(:scorer) { instance_double(MatchScorer, percentage: 87) }

  def render_items(animes:, scorer: nil)
    render_inline(described_class.new(animes: animes, scorer: scorer))
  end

  it "renders one item for each anime" do
    render_items(animes: [ monster, create(:title, :tmdb_movie, title: "Frieren") ])

    expect(page).to have_css("li[data-role='catalogue-item']", count: 2)
  end

  it "links each card to the page of its anime" do
    render_items(animes: [ monster ])

    expect(page).to have_link("Monster", href: "/anime/#{monster.id}")
  end

  it "shows the poster of each anime" do
    render_items(animes: [ monster ])

    expect(page).to have_css("img.na-poster-card__image[src='https://image.tmdb.org/t/p/w342/monster.jpg']")
  end

  it "shows the match of each anime when it has a scorer" do
    render_items(animes: [ monster ], scorer: scorer)

    expect(page).to have_css(".na-badge-match [aria-hidden='true']", text: "87%")
    expect(scorer).to have_received(:percentage).with(monster)
  end

  it "shows no match without a scorer" do
    render_items(animes: [ monster ])

    expect(page).to have_no_css(".na-badge-match")
  end

  it "renders nothing for no anime" do
    render_items(animes: [])

    expect(page).to have_no_css("li")
  end

  describe "the anime of the watchlist" do
    it "marks the anime whose id it is given, and only them" do
      monster = create(:title, :tmdb_movie, title: "Monster")
      pluto = create(:title, :tmdb_movie, title: "Pluto")

      render_inline(described_class.new(animes: [ monster, pluto ], listed_ids: Set.new([ monster.id ])))

      expect(page.find("li", text: "Monster")).to have_css(".na-poster-card__listed")
      expect(page.find("li", text: "Pluto")).to have_no_css(".na-poster-card__listed")
    end
  end
  describe "the platforms of the anime" do
    let(:netflix) { create(:streaming_platform, name: "Netflix", slug: "netflix") }

    it "shows the platforms that are known for an anime" do
      render_inline(described_class.new(animes: [ monster ], platforms_by_title: { monster.id => [ netflix ] }))

      expect(page).to have_css(".na-platform-badges .visually-hidden", text: "Disponible sur Netflix")
    end

    it "shows no platform for an anime that has none" do
      render_inline(described_class.new(animes: [ monster ], platforms_by_title: {}))

      expect(page).to have_no_css(".na-platform-badges")
    end

    it "shows no platform when the platforms are not given" do
      render_items(animes: [ monster ])

      expect(page).to have_no_css(".na-platform-badges")
    end
  end
end
