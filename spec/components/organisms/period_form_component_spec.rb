require "rails_helper"

RSpec.describe Organisms::PeriodFormComponent, type: :component do
  def render_form(from: nil, to: nil, kind: nil)
    period = ReleasePeriod.new(from: from, to: to, today: Date.new(2026, 10, 23))
    render_inline(described_class.new(period: period, kind: kind))
  end

  it "is a form that reads the calendar with a GET, so that the address can be shared" do
    render_form

    expect(page).to have_css("form[method='get'][action='/calendrier']")
  end

  it "offers the first and the last day, filled with the period shown" do
    render_form

    expect(page).to have_field("Du", type: "date", with: "2026-10-23")
    expect(page).to have_field("Au", type: "date", with: "2026-10-29")
  end

  it "keeps the kind that was chosen" do
    render_form(kind: "movies")

    expect(page).to have_css("input[type='hidden'][name='kind'][value='movies']", visible: :all)
  end

  it "sends no kind when none was chosen" do
    render_form

    expect(page).to have_no_css("input[name='kind']", visible: :all)
  end

  it "has a button to show the releases" do
    render_form

    expect(page).to have_button("Voir les sorties")
  end

  it "says nothing when the period can be used" do
    render_form(from: "2026-12-20", to: "2026-12-27")

    expect(page).to have_no_css("[role='alert']")
    expect(page).to have_no_css(".is-invalid")
  end

  {
    unreadable_date: [ { from: "tomorrow", to: "2026-12-27" }, "Une des dates n'est pas valide" ],
    ends_before_start: [ { from: "2026-12-27", to: "2026-12-20" }, "La date de fin doit être le même jour ou après la date de début" ],
    too_long: [ { from: "2026-01-01", to: "2026-04-03" }, "La période ne peut pas dépasser 92 jours" ]
  }.each do |error, (dates, message)|
    it "explains a period that is #{error.to_s.humanize.downcase} and flags the dates" do
      render_form(**dates)

      expect(page).to have_css("[role='alert']", text: message)
      expect(page).to have_text("Voici les 7 jours à partir d'aujourd'hui")
      expect(page).to have_css("input.is-invalid[aria-invalid='true']", count: 2)
    end
  end
end
