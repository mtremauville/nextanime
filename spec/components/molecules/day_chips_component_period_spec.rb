require "rails_helper"

RSpec.describe Molecules::DayChipsComponent, type: :component do
  def days_of(length)
    first_day = Date.new(2026, 10, 1)
    ReleaseCalendar.new(country_code: "FR", period: ReleasePeriod.new(from: first_day, to: first_day + length - 1)).days
  end

  it "is shown for a period of 14 days" do
    render_inline(described_class.new(days: days_of(14)))

    expect(page).to have_css("nav a", count: 14)
  end

  it "is left out for a longer period" do
    render_inline(described_class.new(days: days_of(15)))

    expect(page).to have_no_css("nav")
  end
end
