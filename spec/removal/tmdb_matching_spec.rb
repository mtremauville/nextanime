require "rails_helper"

# The matching of an AniList anime with a film or a series of TMDB is gone: titles come from TMDB.
RSpec.describe "Removal of the AniList to TMDB matching" do
  %w[tmdb_matches streaming_links].each do |table|
    it "has no #{table} table" do
      expect(ActiveRecord::Base.connection.table_exists?(table)).to be(false)
    end
  end

  %w[
    TmdbMatch StreamingLink SyncStreamingAvailabilitiesJob SyncStreamingAvailabilitiesBatchJob
    Tmdb::AnimeLinker Tmdb::TitleMatcher Tmdb::TitleNormalizer Tmdb::AvailabilitySync
  ].each do |name|
    it "has no #{name}" do
      expect(Object.const_defined?(name)).to be(false)
    end
  end

  it "no longer links a title to a match or to streaming links" do
    expect(Title.reflect_on_all_associations.map(&:name)).not_to include(:tmdb_match, :streaming_links)
  end

  it "no longer links a streaming platform to streaming links" do
    expect(StreamingPlatform.reflect_on_association(:streaming_links)).to be_nil
  end

  it "keeps only the replacement of offers in the importer" do
    expect(Tmdb::AvailabilityImporter.public_instance_methods(false)).to contain_exactly(:replace_offers)
  end

  it "no longer searches TMDB by title, which only served the matching" do
    expect(Tmdb::Client.public_instance_methods(false)).not_to include(:search)
  end
end
