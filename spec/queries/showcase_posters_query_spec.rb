require "rails_helper"

RSpec.describe ShowcasePostersQuery do
  it "gives the poster of each title of the landing page, by name" do
    death_note = create(:title, :tmdb_movie, kind: :tv, tmdb_id: 13_916, poster_path: "/death-note.jpg")
    perfect_blue = create(:title, :tmdb_movie, kind: :movie, tmdb_id: 10_494, poster_path: "/perfect-blue.jpg")

    expect(described_class.new.call).to eq(
      death_note: death_note.poster_url,
      perfect_blue: perfect_blue.poster_url
    )
  end

  it "leaves out a title that is not in the database" do
    expect(described_class.new.call).to eq({})
  end

  it "leaves out a title that has no poster" do
    create(:title, :tmdb_movie, kind: :tv, tmdb_id: 13_916, poster_path: nil)

    expect(described_class.new.call).to eq({})
  end

  it "ignores the other titles" do
    create(:title, :tmdb_movie, kind: :tv, tmdb_id: 999_999, poster_path: "/other.jpg")

    expect(described_class.new.call).to eq({})
  end

  it "does not take a film for the series that has the same TMDB id" do
    create(:title, :tmdb_movie, kind: :movie, tmdb_id: 13_916, poster_path: "/a-film.jpg")

    expect(described_class.new.call).to eq({})
  end
end
