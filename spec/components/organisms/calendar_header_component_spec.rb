require "rails_helper"

RSpec.describe Organisms::CalendarHeaderComponent, type: :component do
  def render_header(from)
    render_inline(described_class.new(calendar: ReleaseCalendar.new(country_code: "FR", period: ReleasePeriod.new(from: from))))
  end

  it "shows the eyebrow of the page" do
    render_header(Date.new(2026, 10, 23))

    expect(page).to have_css("header p", text: "Calendrier")
  end

  it "titles the page without any season" do
    render_header(Date.new(2026, 10, 23))

    expect(page).to have_css("h1", text: "Les sorties")
    expect(page).to have_no_text("Automne")
    expect(page).to have_no_text("Simulcast")
  end

  it "gives the range of the seven days when they stay in one month" do
    render_header(Date.new(2026, 10, 23))

    expect(page).to have_text("Du 23 au 29 octobre")
  end

  it "gives both months when the seven days span two months" do
    render_header(Date.new(2026, 10, 28))

    expect(page).to have_text("Du 28 octobre au 3 novembre")
  end
end
