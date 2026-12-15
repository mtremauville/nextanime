require "rails_helper"

RSpec.describe Organisms::ReleaseKindFilterComponent, type: :component do
  def render_filter(kind: nil, carried: {}, count: 12)
    render_inline(described_class.new(kind: kind, carried: carried, count: count))
  end

  it "is a group named after what it does" do
    render_filter

    expect(page).to have_css("[role='group'][aria-label='Filtrer par type']")
  end

  it "offers all the releases, the films and the series" do
    render_filter

    expect(page).to have_link("Tous", href: "/calendrier")
    expect(page).to have_link("Films", href: "/calendrier?kind=movies")
    expect(page).to have_link("Séries", href: "/calendrier?kind=series")
  end

  it "marks all of them as the current choice at first" do
    render_filter

    expect(page).to have_css("a[aria-current='true']", text: "Tous", count: 1)
    expect(page).to have_css("a[aria-current='true']", count: 1)
  end

  it "marks the kind that was chosen" do
    render_filter(kind: "movies")

    expect(page).to have_css("a[aria-current='true']", text: "Films", count: 1)
    expect(page).to have_css("a[aria-current='true']", count: 1)
  end

  it "keeps the period in the links" do
    render_filter(carried: { from: "2026-12-20", to: "2026-12-27" })

    expect(page).to have_link("Tous", href: "/calendrier?from=2026-12-20&to=2026-12-27")
    expect(page).to have_link("Films", href: "/calendrier?from=2026-12-20&kind=movies&to=2026-12-27")
  end

  it "sums up the releases, in the plural" do
    render_filter(count: 12)

    expect(page).to have_text("12 sorties")
  end

  it "sums up a single release in the singular" do
    render_filter(count: 1)

    expect(page).to have_text(/1 sortie(?!s)/)
  end
end
