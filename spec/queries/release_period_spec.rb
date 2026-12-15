require "rails_helper"

RSpec.describe ReleasePeriod do
  let(:today) { Date.new(2026, 10, 23) }

  def period(from: nil, to: nil) = described_class.new(from: from, to: to, today: today)

  describe "without dates" do
    it "covers the seven days from today" do
      expect(period).to have_attributes(first_day: today, last_day: today + 6, length: 7, error: nil)
    end

    it "is valid" do
      expect(period).to be_valid
    end
  end

  describe "with dates" do
    it "reads the first and the last day" do
      expect(period(from: "2026-12-20", to: "2026-12-27")).to have_attributes(
        first_day: Date.new(2026, 12, 20), last_day: Date.new(2026, 12, 27), length: 8, error: nil
      )
    end

    it "accepts a period of a single day" do
      expect(period(from: "2026-12-20", to: "2026-12-20").length).to eq(1)
    end

    it "accepts a period in the past" do
      expect(period(from: "2026-01-01", to: "2026-01-31")).to be_valid
    end

    it "starts today when only the last day is given" do
      expect(period(to: "2026-10-30")).to have_attributes(first_day: today, last_day: Date.new(2026, 10, 30), error: nil)
    end

    it "covers seven days when only the first day is given" do
      expect(period(from: "2026-12-20")).to have_attributes(first_day: Date.new(2026, 12, 20), last_day: Date.new(2026, 12, 26))
    end

    it "accepts a period of 92 days" do
      expect(period(from: "2026-01-01", to: "2026-04-02")).to have_attributes(length: 92, error: nil)
    end
  end

  describe "a period that cannot be used" do
    {
      "a date that is not a date" => { from: "tomorrow", to: "2026-12-27" },
      "a date that does not exist" => { from: "2026-13-45", to: "2026-12-27" },
      "something else than a text" => { from: [ "2026-12-20" ], to: "2026-12-27" }
    }.each do |description, dates|
      it "names #{description}" do
        expect(period(**dates).error).to eq(:unreadable_date)
      end
    end

    it "names a last day before the first one" do
      expect(period(from: "2026-12-27", to: "2026-12-20").error).to eq(:ends_before_start)
    end

    it "names a period of more than 92 days" do
      expect(period(from: "2026-01-01", to: "2026-04-03").error).to eq(:too_long)
    end

    it "is not valid and falls back to the seven days from today" do
      bad = period(from: "2026-12-27", to: "2026-12-20")

      expect(bad).not_to be_valid
      expect(bad).to have_attributes(first_day: today, last_day: today + 6, length: 7)
    end
  end
end
