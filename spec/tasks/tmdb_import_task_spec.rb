require "rails_helper"
require "rake"

RSpec.describe "tmdb:import" do
  let(:task) { Rake::Task["tmdb:import"] }
  let(:importer) { instance_double(Tmdb::CatalogueImporter, import: report) }
  let(:report) { Tmdb::CatalogueImporter::Report.new(created: 3, updated: 2, failure: nil) }

  before(:all) do
    Rails.application.load_tasks unless Rake::Task.task_defined?("tmdb:import")
  end

  before do
    task.reenable
    allow(Tmdb::CatalogueImporter).to receive(:new).and_return(importer)
    allow($stdout).to receive(:puts)
  end

  it "imports the first 5 pages by default" do
    task.invoke("movie")

    expect(importer).to have_received(:import).with(kind: "movie", pages: 1..5)
  end

  it "accepts another number of pages and the series" do
    task.invoke("tv", "2")

    expect(importer).to have_received(:import).with(kind: "tv", pages: 1..2)
  end

  it "prints the report" do
    task.invoke("movie", "1")

    expect($stdout).to have_received(:puts).with(report.to_s)
  end

  it "refuses a number of pages that is not a number" do
    expect { task.invoke("movie", "many") }.to raise_error(ArgumentError)
  end

  it "refuses a number of pages below one" do
    expect { task.invoke("movie", "0") }.to raise_error(ArgumentError, /at least 1/)
  end
end
