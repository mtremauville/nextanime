require "rails_helper"

RSpec.describe Title, type: :model do
  subject(:title) { build(:title) }

  it "has a valid factory" do
    expect(title).to be_valid
  end

  describe "columns" do
    it { is_expected.to have_db_index(%i[kind tmdb_id]).unique }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:title) }
    it { is_expected.to validate_presence_of(:kind) }
    it { is_expected.to validate_presence_of(:tmdb_id) }

    it "refuses a kind other than movie or tv" do
      expect(build(:title, kind: "book")).not_to be_valid
    end

    it "refuses the same TMDB id twice for the same kind" do
      create(:title, tmdb_id: 603, kind: "movie")
      duplicate = build(:title, tmdb_id: 603, kind: "movie")

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:tmdb_id]).to be_present
    end

    it "accepts the same TMDB id for a film and for a series" do
      create(:title, tmdb_id: 603, kind: "movie")

      expect(build(:title, tmdb_id: 603, kind: "tv")).to be_valid
    end
  end

  describe "database constraints" do
    it "refuses a TMDB id that comes without a kind" do
      title = build(:title, kind: nil)

      expect { title.save(validate: false) }.to raise_error(ActiveRecord::CheckViolation, /titles_tmdb_id_and_kind_together/)
    end

    it "refuses a title that has no source id at all" do
      title = build(:title, kind: nil, tmdb_id: nil)

      expect { title.save(validate: false) }.to raise_error(ActiveRecord::CheckViolation, /titles_have_a_source_id/)
    end
  end

  describe "enums" do
    it "has no enum left but the kind" do
      expect(described_class.defined_enums.keys).to eq(%w[kind])
    end

    it do
      expect(title).to define_enum_for(:kind)
        .with_values(movie: "movie", tv: "tv")
        .backed_by_column_of_type(:string)
        .with_prefix
    end
  end

  describe "associations" do
    it { is_expected.to have_many(:watchlist_entries).dependent(:destroy) }
    it { is_expected.to have_many(:title_genres).dependent(:destroy) }
    it { is_expected.to have_many(:genres).through(:title_genres) }
    it { is_expected.to have_many(:swipes).dependent(:destroy) }
    it { is_expected.to have_many(:recommendations).dependent(:destroy) }
    it { is_expected.to have_many(:streaming_availabilities).dependent(:destroy) }

    it "removes its genre links when destroyed" do
      title = create(:title, genres: [ create(:genre) ])

      expect { title.destroy }.to change(TitleGenre, :count).by(-1)
    end
  end

  describe ".stale" do
    it "keeps the titles that were never enriched or enriched before the date" do
      never = create(:title, enriched_at: nil)
      old = create(:title, enriched_at: 8.days.ago)

      expect(described_class.stale(7.days.ago)).to contain_exactly(never, old)
    end

    it "ignores the titles enriched since the date" do
      create(:title, enriched_at: 1.hour.ago)

      expect(described_class.stale(7.days.ago)).to be_empty
    end

    it "ignores the titles that do not come from TMDB" do
      create(:title, :legacy_anilist, enriched_at: nil)

      expect(described_class.stale(7.days.ago)).to be_empty
    end

    it "starts with the titles that were never enriched, then with the oldest" do
      recent = create(:title, enriched_at: 2.days.ago)
      oldest = create(:title, enriched_at: 30.days.ago)
      never = create(:title, enriched_at: nil)

      expect(described_class.stale(1.day.ago)).to eq([ never, oldest, recent ])
    end
  end

  describe "#display_title" do
    it "is the title" do
      expect(build(:title, title: "Matrix").display_title).to eq("Matrix")
    end
  end

  describe ".most_popular" do
    let!(:niche) { create(:title, popularity: 100) }
    let!(:famous) { create(:title, popularity: 90_000) }
    let!(:unrated) { create(:title, popularity: nil) }
    let!(:common) { create(:title, popularity: 5_000) }

    it "lists the most popular titles first and the unrated ones last" do
      expect(described_class.most_popular(10)).to eq([ famous, common, niche, unrated ])
    end

    it "keeps only the requested number of titles" do
      expect(described_class.most_popular(2)).to eq([ famous, common ])
    end
  end

  describe "keywords" do
    it { is_expected.to have_many(:title_keywords).dependent(:destroy) }
    it { is_expected.to have_many(:keywords).through(:title_keywords) }
  end

  describe "enrichment" do
    it { is_expected.to have_db_column(:enriched_at).of_type(:datetime) }

    describe ".awaiting_enrichment" do
      it "keeps the titles that were never enriched" do
        waiting = create(:title)
        create(:title, enriched_at: Time.current)

        expect(described_class.awaiting_enrichment).to contain_exactly(waiting)
      end

      it "leaves out the titles that come from AniList" do
        create(:title, :legacy_anilist)

        expect(described_class.awaiting_enrichment).to be_empty
      end
    end
  end

  describe "watch_links" do
    it { is_expected.to have_db_column(:watch_links).of_type(:jsonb).with_options(null: false) }

    it "is empty until the title is enriched" do
      expect(described_class.new.watch_links).to eq({})
    end
  end
end
