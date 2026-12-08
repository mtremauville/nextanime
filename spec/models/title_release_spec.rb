require "rails_helper"

RSpec.describe TitleRelease do
  subject(:release) { build(:title_release) }

  it "has a valid factory" do
    expect(release).to be_valid
  end

  it "requires a title" do
    release.title = nil

    expect(release).not_to be_valid
    expect(release.errors).to include(:title)
  end

  it "requires a country code" do
    release.country_code = nil

    expect(release).not_to be_valid
    expect(release.errors).to be_added(:country_code, :blank)
  end

  it "requires a release date" do
    release.release_date = nil

    expect(release).not_to be_valid
    expect(release.errors).to be_added(:release_date, :blank)
  end

  it "accepts a country code of two capital letters" do
    release.country_code = "FR"

    expect(release).to be_valid
  end

  %w[fr FRA F F1].each do |code|
    it "refuses #{code.inspect} as a country code" do
      release.country_code = code

      expect(release).not_to be_valid
    end
  end

  it "knows the release types of TMDB" do
    expect(described_class.release_types.keys).to eq(%w[premiere theatrical_limited theatrical digital physical tv])
  end

  it "refuses a release type that TMDB does not know" do
    release.release_type = "festival"

    expect(release).not_to be_valid
  end

  it "requires a release type" do
    release.release_type = nil

    expect(release).not_to be_valid
  end

  describe "uniqueness" do
    let(:existing) { create(:title_release) }
    let(:duplicate) do
      build(:title_release, title: existing.title, country_code: existing.country_code,
                            release_type: existing.release_type, release_date: existing.release_date)
    end

    it "refuses the same release of the same title twice" do
      expect(duplicate).not_to be_valid
    end

    it "is also guaranteed by the database" do
      expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "accepts the same date in another country" do
      other_country = build(:title_release, title: existing.title, country_code: "BE",
                                            release_type: existing.release_type, release_date: existing.release_date)

      expect(other_country).to be_valid
    end
  end

  it "disappears with its title" do
    release.save!

    expect { release.title.destroy }.to change(described_class, :count).by(-1)
  end
end
