require "rails_helper"

RSpec.describe TitleSyncJob, type: :job do
  let(:report) { Tmdb::EnrichmentSync::Report.new(enriched: [], failed: []) }
  let(:sync) { instance_double(Tmdb::EnrichmentSync) }
  let(:received) { [] }

  before do
    allow(Tmdb::EnrichmentSync).to receive(:new).and_return(sync)
    allow(sync).to receive(:call) do |titles|
      received.concat(titles.to_a)
      report
    end
  end

  it "refreshes the titles that were not enriched for a week" do
    stale = create(:title, :tmdb_movie, enriched_at: 8.days.ago)
    create(:title, :tmdb_movie, enriched_at: 1.day.ago)

    described_class.perform_now

    expect(received).to eq([ stale ])
  end

  it "refreshes at most one batch, the oldest titles first" do
    stub_const("TitleSyncJob::BATCH_SIZE", 2)
    oldest = create(:title, :tmdb_movie, enriched_at: 30.days.ago)
    old = create(:title, :tmdb_movie, enriched_at: 10.days.ago)
    create(:title, :tmdb_movie, enriched_at: 8.days.ago)

    described_class.perform_now

    expect(received).to eq([ oldest, old ])
  end

  it "writes the report in the log" do
    allow(Rails.logger).to receive(:info)

    described_class.perform_now

    expect(Rails.logger).to have_received(:info).with("0 titles processed: 0 enriched, 0 failed")
  end
end
