require "rails_helper"
require "fugit"

RSpec.describe "config/recurring.yml" do
  let(:tasks) { Rails.application.config_for(:recurring, env: "production") }

  it "clears the finished jobs every hour" do
    expect(tasks.fetch(:clear_solid_queue_finished_jobs)).to include(schedule: "every hour at minute 12")
  end

  it "refreshes the stale titles of TMDB every day" do
    expect(tasks.fetch(:sync_tmdb_titles)).to include(class: "TitleSyncJob", schedule: "every day at 4am")
  end

  it "uses a schedule that Solid Queue can read" do
    expect(Fugit.parse(tasks.fetch(:sync_tmdb_titles).fetch(:schedule))).not_to be_nil
  end

  it "no longer synchronizes the availabilities of the AniList anime" do
    expect(tasks).not_to have_key(:sync_streaming_availabilities)
  end
end
