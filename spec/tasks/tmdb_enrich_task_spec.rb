require "rails_helper"
require "rake"

RSpec.describe "tmdb:enrich" do
  let(:task) { Rake::Task["tmdb:enrich"] }
  let(:sync) { instance_double(Tmdb::EnrichmentSync, call: report) }
  let(:report) { Tmdb::EnrichmentSync::Report.new(enriched: [], failed: []) }

  before(:all) do
    Rails.application.load_tasks unless Rake::Task.task_defined?("tmdb:enrich")
  end

  before do
    task.reenable
    allow(Tmdb::EnrichmentSync).to receive(:new).and_return(sync)
    allow($stdout).to receive(:puts)
  end

  def tmdb_title(tmdb_id, **attributes)
    create(:title, anilist_id: nil, title_romaji: nil, kind: "movie", tmdb_id: tmdb_id, title: "Title #{tmdb_id}", **attributes)
  end

  context "with a double for the titles awaiting enrichment" do
    let(:awaiting) { double("awaiting titles", most_popular: []) } # rubocop:disable RSpec/VerifiedDoubles

    before { allow(Title).to receive(:awaiting_enrichment).and_return(awaiting) }

    it "takes the 100 most popular titles by default" do
      task.invoke

      expect(awaiting).to have_received(:most_popular).with(100)
    end

    it "accepts another limit" do
      task.invoke("25")

      expect(awaiting).to have_received(:most_popular).with(25)
    end

    it "refuses a limit that is not a number" do
      expect { task.invoke("many") }.to raise_error(ArgumentError)
    end
  end

  it "enriches only the titles that are still awaiting it" do
    awaiting = tmdb_title(1, popularity: 10)
    tmdb_title(2, popularity: 900, enriched_at: Time.current)
    create(:title, popularity: 5000)

    task.invoke

    expect(sync).to have_received(:call) { |titles| expect(titles.to_a).to eq([ awaiting ]) }
  end

  it "prints the report" do
    task.invoke

    expect($stdout).to have_received(:puts).with(report.to_s)
  end
end
