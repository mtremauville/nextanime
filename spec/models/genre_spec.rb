require "rails_helper"

RSpec.describe Genre, type: :model do
  subject(:genre) { build(:genre) }

  it "has a valid factory" do
    expect(genre).to be_valid
  end

  describe "associations" do
    it { is_expected.to have_many(:title_genres).dependent(:destroy) }
    it { is_expected.to have_many(:titles).through(:title_genres) }
  end

  describe "columns" do
    it { is_expected.to have_db_column(:name).of_type(:string).with_options(null: false) }
    it { is_expected.to have_db_index(:name).unique(true) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_uniqueness_of(:name) }
  end

  it "refuses the same TMDB id twice" do
    create(:genre, name: "Action", tmdb_genre_id: 28)
    duplicate = build(:genre, name: "Aventure", tmdb_genre_id: 28)

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:tmdb_genre_id]).to be_present
  end

  describe ".from_tmdb" do
    it "creates the genre when it is unknown" do
      genre = nil

      expect { genre = described_class.from_tmdb(id: 28, name: "Action") }.to change(described_class, :count).by(1)
      expect(genre).to have_attributes(tmdb_genre_id: 28, name: "Action")
    end

    it "returns the genre already known by its TMDB id and refreshes its name" do
      known = create(:genre, name: "Action", tmdb_genre_id: 28)

      genre = nil
      expect { genre = described_class.from_tmdb(id: 28, name: "Action et aventure") }.not_to change(described_class, :count)
      expect(genre).to eq(known)
      expect(genre.reload.name).to eq("Action et aventure")
    end

    it "adopts a genre of the same name that has no TMDB id yet" do
      legacy = create(:genre, name: "Action", tmdb_genre_id: nil)

      genre = nil
      expect { genre = described_class.from_tmdb(id: 28, name: "Action") }.not_to change(described_class, :count)
      expect(genre).to eq(legacy)
      expect(genre.reload.tmdb_genre_id).to eq(28)
    end
  end
end
