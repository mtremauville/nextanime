require "rails_helper"

RSpec.describe ReleaseCalendar do
  let(:friday) { Date.new(2026, 10, 23) }
  let(:calendar) { described_class.new(country_code: "FR", period: ReleasePeriod.new(from: friday)) }

  def film_released(day, type: "theatrical", country: "FR", **attributes)
    create(:title, :tmdb_movie, **attributes).tap do |film|
      TitleRelease.create!(title: film, country_code: country, release_type: type, release_date: day)
    end
  end

  def series(**attributes) = create(:title, :tmdb_movie, kind: :tv, **attributes)

  def releases_of(day) = calendar.days.find { |entry| entry.date == day }.releases

  def titles_of(day) = releases_of(day).map(&:title)

  describe "#days" do
    it "covers the seven days from the given one" do
      expect(calendar.days.map(&:date)).to eq((0..6).map { |offset| friday + offset })
    end

    it "starts today unless told otherwise" do
      expect(described_class.new(country_code: "FR").days.first.date).to eq(Date.current)
    end

    it "gives every day, even when nothing is released" do
      expect(calendar.days.map(&:releases)).to all(be_empty)
    end

    it "orders the releases of a day by popularity, the most popular first" do
      quiet = film_released(friday, popularity: 10)
      popular = film_released(friday, popularity: 50)

      expect(titles_of(friday)).to eq([ popular, quiet ])
    end

    it "leaves out what is released before the first day or after the last one" do
      film_released(friday - 1)
      film_released(friday + 7)

      expect(calendar.days.flat_map(&:releases)).to be_empty
    end

    it "keeps the releases of the whole last day" do
      last_day_film = film_released(friday + 6)

      expect(titles_of(friday + 6)).to eq([ last_day_film ])
    end
  end

  describe "a chosen period" do
    it "covers every day of a longer period" do
      long_calendar = described_class.new(country_code: "FR", period: ReleasePeriod.new(from: friday, to: friday + 29))

      expect(long_calendar.days.size).to eq(30)
    end

    it "shows the releases of a past period" do
      film = film_released(Date.new(2026, 1, 10))
      past_calendar = described_class.new(country_code: "FR", period: ReleasePeriod.new(from: Date.new(2026, 1, 1), to: Date.new(2026, 1, 31)))

      expect(past_calendar.days.flat_map(&:releases).map(&:title)).to eq([ film ])
    end
  end

  describe "a kind" do
    let!(:film) { film_released(friday) }
    let!(:running_series) { series(release_date: friday) }

    def titles_of_kind(kind)
      kind_calendar = described_class.new(country_code: "FR", period: ReleasePeriod.new(from: friday), kind: kind)
      kind_calendar.days.first.releases.map(&:title)
    end

    it "keeps only the films" do
      expect(titles_of_kind("movie")).to eq([ film ])
    end

    it "keeps only the series" do
      expect(titles_of_kind("tv")).to eq([ running_series ])
    end

    it "keeps everything without a kind" do
      expect(titles_of_kind(nil)).to match_array([ film, running_series ])
    end
  end

  describe "#count" do
    it "counts the releases of the period" do
      film_released(friday)
      film_released(friday + 2)

      expect(calendar.count).to eq(2)
    end
  end

  describe "the films" do
    it "puts a film on its release day, with the type of the release" do
      film = film_released(friday + 1)

      expect(titles_of(friday)).to be_empty
      expect(releases_of(friday + 1).map { |release| [ release.title, release.label ] }).to eq([ [ film, :theatrical ] ])
    end

    %w[theatrical_limited digital].each do |release_type|
      it "shows a #{release_type} release" do
        film = film_released(friday, type: release_type)

        expect(releases_of(friday).map(&:label)).to eq([ release_type.to_sym ])
        expect(titles_of(friday)).to eq([ film ])
      end
    end

    %w[premiere physical tv].each do |release_type|
      it "leaves out a #{release_type} release" do
        film_released(friday, type: release_type)

        expect(calendar.days.flat_map(&:releases)).to be_empty
      end
    end

    it "leaves out a release in another country" do
      film_released(friday, country: "US")

      expect(calendar.days.flat_map(&:releases)).to be_empty
    end
  end

  describe "the series" do
    it "shows a series on the day of its first broadcast" do
      new_series = series(release_date: friday + 2)

      expect(releases_of(friday + 2).map { |release| [ release.title, release.label ] }).to eq([ [ new_series, :series_premiere ] ])
    end

    it "shows a series on the day of its next broadcast" do
      running_series = series(release_date: friday - 100, next_air_date: friday + 3)

      expect(releases_of(friday + 3).map { |release| [ release.title, release.label ] }).to eq([ [ running_series, :next_episode ] ])
    end

    it "shows a series once when its first and next broadcasts are the same day" do
      new_series = series(release_date: friday + 1, next_air_date: friday + 1)

      expect(releases_of(friday + 1).map { |release| [ release.title, release.label ] }).to eq([ [ new_series, :series_premiere ] ])
    end

    it "leaves out a title that does not come from TMDB" do
      create(:title, release_date: friday, next_air_date: friday)

      expect(calendar.days.flat_map(&:releases)).to be_empty
    end
  end

  describe "a day" do
    it "knows whether it is today" do
      days = described_class.new(country_code: "FR", period: ReleasePeriod.new(from: Date.current - 1)).days

      expect(days.map(&:today?)).to eq([ false, true, false, false, false, false, false ])
    end
  end

  describe "#empty?" do
    it "is true when nothing is released in the seven days" do
      expect(calendar).to be_empty
    end

    it "is false as soon as something is released" do
      film_released(friday + 3)

      expect(calendar).not_to be_empty
    end
  end
end
