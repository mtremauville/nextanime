require "rails_helper"

# What the move to TMDB left behind must stay gone.
RSpec.describe "the tables of the AniList data" do
  %w[studios anime_studios tags anime_tags].each do |table|
    it "has no #{table} table" do
      expect(ActiveRecord::Base.connection.table_exists?(table)).to be(false)
    end
  end
end
