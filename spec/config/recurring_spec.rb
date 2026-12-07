require "rails_helper"

RSpec.describe "config/recurring.yml" do
  let(:tasks) { Rails.application.config_for(:recurring, env: "production") }

  it "clears the finished jobs every hour" do
    expect(tasks.fetch(:clear_solid_queue_finished_jobs)).to include(schedule: "every hour at minute 12")
  end

  it "no longer synchronizes the availabilities of the AniList anime" do
    expect(tasks).not_to have_key(:sync_streaming_availabilities)
  end
end
