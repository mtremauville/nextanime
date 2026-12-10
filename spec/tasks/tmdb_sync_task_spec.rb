require "rails_helper"
require "rake"

RSpec.describe "tmdb:sync" do
  let(:task) { Rake::Task["tmdb:sync"] }
  let(:report) { Tmdb::EnrichmentSync::Report.new(enriched: [], failed: []) }
  let(:sync) { instance_double(Tmdb::EnrichmentSync) }
  let(:received) { [] }

  before(:all) do
    Rails.application.load_tasks unless Rake::Task.task_defined?("tmdb:sync")
  end

  before do
    task.reenable
    allow(Tmdb::EnrichmentSync).to receive(:new).and_return(sync)
    allow(sync).to receive(:call) do |titles|
      received.concat(titles.to_a)
      report
    end
    allow($stdout).to receive(:puts)
  end

  it "refreshes only the titles that were not enriched for a week" do
    stale = create(:title, :tmdb_movie, enriched_at: 8.days.ago)
    create(:title, :tmdb_movie, enriched_at: 1.day.ago)

    task.invoke

    expect(received).to eq([ stale ])
  end

  it "takes one batch of the oldest titles by default" do
    stub_const("TitleSyncJob::BATCH_SIZE", 1)
    oldest = create(:title, :tmdb_movie, enriched_at: 30.days.ago)
    create(:title, :tmdb_movie, enriched_at: 10.days.ago)

    task.invoke

    expect(received).to eq([ oldest ])
  end

  it "accepts another limit" do
    oldest = create(:title, :tmdb_movie, enriched_at: 30.days.ago)
    create(:title, :tmdb_movie, enriched_at: 10.days.ago)

    task.invoke("1")

    expect(received).to eq([ oldest ])
  end

  it "refuses a limit that is not a number" do
    expect { task.invoke("many") }.to raise_error(ArgumentError)
  end

  it "prints the report" do
    task.invoke

    expect($stdout).to have_received(:puts).with(report.to_s)
  end
end
