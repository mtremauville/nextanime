require "rails_helper"
require "rake"

RSpec.describe "tmdb:import_releases" do
  let(:task) { Rake::Task["tmdb:import_releases"] }
  let(:importer) { instance_double(Tmdb::ReleasesImporter, import: report) }
  let(:report) { Tmdb::ReleasesImporter::Report.new(created: 3, updated: 2, releases: 5, failure: nil) }

  before(:all) do
    Rails.application.load_tasks unless Rake::Task.task_defined?("tmdb:import_releases")
  end

  before do
    task.reenable
    allow(Tmdb::ReleasesImporter).to receive(:new).and_return(importer)
    allow($stdout).to receive(:puts)
  end

  it "imports the films released over the period in the country" do
    task.invoke("2026-01-01", "2026-03-31", "FR")

    expect(importer).to have_received(:import).with(from: Date.new(2026, 1, 1), to: Date.new(2026, 3, 31), country: "FR")
  end

  it "accepts the country in lowercase" do
    task.invoke("2026-01-01", "2026-03-31", "fr")

    expect(importer).to have_received(:import).with(from: Date.new(2026, 1, 1), to: Date.new(2026, 3, 31), country: "FR")
  end

  it "prints the report" do
    task.invoke("2026-01-01", "2026-03-31", "FR")

    expect($stdout).to have_received(:puts).with(report.to_s)
  end

  it "explains how to use it when an argument is missing" do
    expect { task.invoke("2026-01-01", "2026-03-31") }.to raise_error(ArgumentError, /Usage: tmdb:import_releases\[from,to,country\]/)
  end

  it "refuses a date that is not a date" do
    expect { task.invoke("soon", "2026-03-31", "FR") }.to raise_error(ArgumentError, /invalid date/)
  end
end
