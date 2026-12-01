require "rails_helper"

RSpec.describe Title, type: :model do
  subject(:anime) { build(:title) }

  it "has a valid factory" do
    expect(anime).to be_valid
  end

  describe "columns" do
    it { is_expected.to have_db_column(:anilist_id).of_type(:integer).with_options(null: true) }
    it { is_expected.to have_db_column(:title_romaji).of_type(:string).with_options(null: true) }
    it { is_expected.to have_db_index(%i[kind tmdb_id]).unique }
    it { is_expected.to have_db_column(:description).of_type(:text) }
    it { is_expected.to have_db_column(:next_airing_at).of_type(:datetime) }
    it { is_expected.to have_db_index(:anilist_id).unique(true) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:anilist_id) }
    it { is_expected.to validate_uniqueness_of(:anilist_id) }
    it { is_expected.to validate_presence_of(:title_romaji) }

    it do
      expect(anime).to validate_numericality_of(:average_score)
        .only_integer.is_greater_than_or_equal_to(0).is_less_than_or_equal_to(100).allow_nil
    end

    it { is_expected.to validate_numericality_of(:episodes).only_integer.is_greater_than(0).allow_nil }
    it { is_expected.to validate_numericality_of(:duration).only_integer.is_greater_than(0).allow_nil }
  end

  describe "enums" do
    it do
      expect(anime).to define_enum_for(:format)
        .with_values(tv: "TV", tv_short: "TV_SHORT", movie: "MOVIE", special: "SPECIAL",
                     ova: "OVA", ona: "ONA", music: "MUSIC")
        .backed_by_column_of_type(:string)
        .with_prefix
    end

    it do
      expect(anime).to define_enum_for(:airing_status)
        .with_values(finished: "FINISHED", releasing: "RELEASING", not_yet_released: "NOT_YET_RELEASED",
                     cancelled: "CANCELLED", hiatus: "HIATUS")
        .backed_by_column_of_type(:string)
        .with_prefix(:airing)
    end

    it do
      expect(anime).to define_enum_for(:season)
        .with_values(winter: "WINTER", spring: "SPRING", summer: "SUMMER", fall: "FALL")
        .backed_by_column_of_type(:string)
        .with_prefix
    end

    it "is invalid, instead of raising, for a value AniList may add later" do
      anime.format = "MANGA"

      expect(anime).not_to be_valid
    end

    it "accepts the raw AniList value" do
      anime.airing_status = "NOT_YET_RELEASED"

      expect(anime).to be_airing_not_yet_released
    end
  end

  describe "associations" do
    it { is_expected.to have_many(:watchlist_entries).dependent(:destroy) }
    it { is_expected.to have_many(:title_genres).dependent(:destroy) }
    it { is_expected.to have_many(:genres).through(:title_genres) }

    it { is_expected.to have_many(:anime_tags).dependent(:destroy) }
    it { is_expected.to have_many(:tags).through(:anime_tags) }

    it { is_expected.to have_many(:anime_studios).dependent(:destroy) }
    it { is_expected.to have_many(:studios).through(:anime_studios) }
    it { is_expected.to have_many(:swipes).dependent(:destroy) }
    it { is_expected.to have_many(:recommendations).dependent(:destroy) }
    it { is_expected.to have_many(:streaming_links).dependent(:destroy) }
    it { is_expected.to have_many(:streaming_availabilities).dependent(:destroy) }
    it { is_expected.to have_one(:tmdb_match).dependent(:destroy) }
    it "removes its genre links when destroyed" do
      anime = create(:title, genres: [ create(:genre) ])

      expect { anime.destroy }.to change(TitleGenre, :count).by(-1)
    end
  end

  describe ".to_sync" do
    it "keeps the anime that are airing or not yet released" do
      airing = create(:title, airing_status: :releasing)
      upcoming = create(:title, airing_status: :not_yet_released)

      expect(described_class.to_sync).to contain_exactly(airing, upcoming)
    end

    it "ignores the anime that are over" do
      create(:title, airing_status: :finished)
      create(:title, airing_status: :cancelled)
      create(:title, airing_status: nil)

      expect(described_class.to_sync).to be_empty
    end

    it "starts with the least recently synchronized anime" do
      recent = create(:title, airing_status: :releasing, synced_at: 1.hour.ago)
      oldest = create(:title, airing_status: :releasing, synced_at: 3.days.ago)
      never = create(:title, airing_status: :releasing, synced_at: nil)

      expect(described_class.to_sync).to eq([ never, oldest, recent ])
    end
  end

  describe "#main_studio" do
    let(:anime) { create(:title) }
    let(:main_studio) { create(:studio) }

    it "returns the studio flagged as main" do
      create(:anime_studio, title: anime, studio: create(:studio), main: false)
      create(:anime_studio, title: anime, studio: main_studio, main: true)

      expect(anime.main_studio).to eq(main_studio)
    end

    it "is nil when no studio is flagged as main" do
      create(:anime_studio, title: anime, main: false)

      expect(anime.main_studio).to be_nil
    end
  end

  describe "#display_title" do
    it "prefers the English title" do
      anime = build(:title, title_romaji: "Shingeki no Kyojin", title_english: "Attack on Titan")

      expect(anime.display_title).to eq("Attack on Titan")
    end

    it "falls back to the romaji title when there is no English title" do
      anime = build(:title, title_romaji: "Shingeki no Kyojin", title_english: nil)

      expect(anime.display_title).to eq("Shingeki no Kyojin")
    end

    it "falls back to the romaji title when the English title is blank" do
      anime = build(:title, title_romaji: "Shingeki no Kyojin", title_english: "")

      expect(anime.display_title).to eq("Shingeki no Kyojin")
    end
  end
  describe ".most_popular" do
    let!(:niche) { create(:title, popularity: 100) }
    let!(:famous) { create(:title, popularity: 90_000) }
    let!(:unrated) { create(:title, popularity: nil) }
    let!(:common) { create(:title, popularity: 5_000) }

    it "lists the most popular anime first and the unrated ones last" do
      expect(described_class.most_popular(10)).to eq([ famous, common, niche, unrated ])
    end

    it "keeps only the requested number of anime" do
      expect(described_class.most_popular(2)).to eq([ famous, common ])
    end
  end

  describe "a title from TMDB" do
    let(:tmdb_attributes) { { anilist_id: nil, title_romaji: nil, kind: "movie", tmdb_id: 603, title: "Matrix" } }

    it "is valid with a kind, a TMDB id and a title, without AniList data" do
      expect(build(:title, **tmdb_attributes)).to be_valid
    end

    it "requires a title" do
      title = build(:title, **tmdb_attributes, title: nil)

      expect(title).not_to be_valid
      expect(title.errors[:title]).to be_present
    end

    it "requires a kind" do
      title = build(:title, **tmdb_attributes, kind: nil)

      expect(title).not_to be_valid
      expect(title.errors[:kind]).to be_present
    end

    it "refuses a kind other than movie or tv" do
      expect(build(:title, **tmdb_attributes, kind: "book")).not_to be_valid
    end

    it "refuses the same TMDB id twice for the same kind" do
      create(:title, **tmdb_attributes)
      duplicate = build(:title, **tmdb_attributes)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:tmdb_id]).to be_present
    end

    it "accepts the same TMDB id for a film and for a series" do
      create(:title, **tmdb_attributes)

      expect(build(:title, **tmdb_attributes, kind: "tv")).to be_valid
    end

    it "is refused by the database when the TMDB id comes without a kind" do
      title = build(:title, **tmdb_attributes, kind: nil)

      expect { title.save(validate: false) }.to raise_error(ActiveRecord::CheckViolation, /titles_tmdb_id_and_kind_together/)
    end

    it "is refused by the database when it has no source id at all" do
      title = build(:title, anilist_id: nil, kind: nil, tmdb_id: nil, title_romaji: "Orphan")

      expect { title.save(validate: false) }.to raise_error(ActiveRecord::CheckViolation, /titles_have_a_source_id/)
    end

    describe "#display_title" do
      it "is the TMDB title when there is no AniList data" do
        expect(build(:title, **tmdb_attributes).display_title).to eq("Matrix")
      end

      it "prefers the TMDB title to the AniList ones" do
        title = build(:title, title: "Matrix", title_english: "The Matrix", title_romaji: "Matorikkusu")

        expect(title.display_title).to eq("Matrix")
      end
    end
  end

  it "still requires an AniList id when it has no TMDB id" do
    title = build(:title, anilist_id: nil, tmdb_id: nil, kind: nil)

    expect(title).not_to be_valid
    expect(title.errors[:anilist_id]).to be_present
  end

  describe "keywords" do
    it { is_expected.to have_many(:title_keywords).dependent(:destroy) }
    it { is_expected.to have_many(:keywords).through(:title_keywords) }
  end

  describe "enrichment" do
    let(:tmdb_attributes) { { anilist_id: nil, title_romaji: nil, kind: "movie", title: "Matrix" } }

    it { is_expected.to have_db_column(:enriched_at).of_type(:datetime) }

    describe ".awaiting_enrichment" do
      it "keeps the TMDB titles that were never enriched" do
        waiting = create(:title, **tmdb_attributes, tmdb_id: 1)
        create(:title, **tmdb_attributes, tmdb_id: 2, enriched_at: Time.current)

        expect(described_class.awaiting_enrichment).to contain_exactly(waiting)
      end

      it "leaves out the titles that come from AniList" do
        create(:title)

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
