require "rails_helper"

RSpec.describe Title, "details from TMDB" do
  subject(:title) { build(:title, :tmdb_movie) }

  %i[runtime number_of_seasons number_of_episodes].each do |attribute|
    describe attribute.to_s do
      it "accepts nothing" do
        title[attribute] = nil

        expect(title).to be_valid
      end

      it "accepts zero" do
        title[attribute] = 0

        expect(title).to be_valid
      end

      it "rejects a negative number" do
        title[attribute] = -1

        expect(title).not_to be_valid
        expect(title.errors.of_kind?(attribute, :greater_than_or_equal_to)).to be(true)
      end

      it "rejects a fraction" do
        title[attribute] = 1.5

        expect(title).not_to be_valid
        expect(title.errors.of_kind?(attribute, :not_an_integer)).to be(true)
      end
    end
  end

  it "has no detail until TMDB gives one" do
    expect(create(:title, :tmdb_movie)).to have_attributes(
      runtime: nil, status: nil, number_of_seasons: nil, number_of_episodes: nil, next_air_date: nil
    )
  end

  it "keeps the details that TMDB gives" do
    stored = create(
      :title, :tmdb_movie,
      runtime: 136, status: "Returning Series", number_of_seasons: 3, number_of_episodes: 30,
      next_air_date: Date.new(2027, 1, 15)
    )

    expect(stored.reload).to have_attributes(
      runtime: 136, status: "Returning Series", number_of_seasons: 3, number_of_episodes: 30,
      next_air_date: Date.new(2027, 1, 15)
    )
  end
end
