require "rails_helper"

# What the move to TMDB left behind must stay gone.
RSpec.describe "the tables of the AniList data" do
  %w[studios anime_studios tags anime_tags].each do |table|
    it "has no #{table} table" do
      expect(ActiveRecord::Base.connection.table_exists?(table)).to be(false)
    end
  end
end

# The columns of the AniList data are gone too: a title is a film or a series of TMDB.
RSpec.describe "the columns of the AniList data" do
  %w[
    anilist_id title_romaji title_english title_native description cover_image_url banner_image_url
    format airing_status season season_year episodes duration average_score
    start_date end_date next_episode next_airing_at
  ].each do |column|
    it "has no #{column} column on the titles" do
      expect(Title.column_names).not_to include(column)
    end
  end

  it "has no index on the AniList id" do
    expect(ActiveRecord::Base.connection.index_name_exists?(:titles, "index_titles_on_anilist_id")).to be(false)
  end
end
