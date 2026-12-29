require "rails_helper"

RSpec.describe RecommendationBuilder, "candidates" do
  let(:profile) { create(:user).create_taste_profile! }

  it "only recommends titles that come from TMDB" do
    from_tmdb = create(:title, :tmdb_movie)
    create(:title, :anilist)

    recommended_ids = described_class.new(profile).call.pluck(:title_id)

    expect(recommended_ids).to eq([ from_tmdb.id ])
  end
end
