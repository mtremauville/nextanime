require "rails_helper"

RSpec.describe Tmdb::TitleEnricher, "details of the sheet" do
  subject(:enricher) { described_class.new(client: client, availabilities: availabilities) }

  let(:client) { instance_double(Tmdb::Client, details: sheet) }
  let(:availabilities) { instance_double(Tmdb::AvailabilityImporter, replace_offers: {}) }
  let(:fixture) { "details_movie" }
  let(:extra) { {} }
  let(:sheet) { JSON.parse(file_fixture("tmdb/#{fixture}.json").read).merge(extra) }
  let(:title) { create(:title, :tmdb_movie) }

  describe "#enrich" do
    context "with a film" do
      let(:extra) { { "runtime" => 136, "status" => "Released" } }

      it "stores its duration and its status" do
        enricher.enrich(title)

        expect(title.reload).to have_attributes(runtime: 136, status: "Released")
      end

      it "leaves out what only a series has" do
        enricher.enrich(title)

        expect(title.reload).to have_attributes(number_of_seasons: nil, number_of_episodes: nil, next_air_date: nil)
      end
    end

    [ 0, nil ].each do |minutes|
      context "when TMDB gives #{minutes.inspect} as the duration" do
        let(:extra) { { "runtime" => minutes } }

        it "stores no duration" do
          title.update!(runtime: 90)

          enricher.enrich(title)

          expect(title.reload.runtime).to be_nil
        end
      end
    end

    context "with a series that is still running" do
      let(:fixture) { "details_tv" }
      let(:title) { create(:title, :tmdb_movie, kind: "tv") }
      let(:extra) do
        {
          "status" => "Returning Series", "number_of_seasons" => 3, "number_of_episodes" => 30,
          "next_episode_to_air" => { "air_date" => "2027-01-15" }
        }
      end

      it "stores its status, its seasons, its episodes and its next broadcast" do
        enricher.enrich(title)

        expect(title.reload).to have_attributes(
          status: "Returning Series", number_of_seasons: 3, number_of_episodes: 30,
          next_air_date: Date.new(2027, 1, 15)
        )
      end
    end

    context "with a series that is over" do
      let(:fixture) { "details_tv" }
      let(:title) { create(:title, :tmdb_movie, kind: "tv", next_air_date: Date.new(2026, 1, 1)) }
      let(:extra) do
        { "status" => "Ended", "number_of_seasons" => 2, "number_of_episodes" => 20, "next_episode_to_air" => nil }
      end

      it "stores its status and no next broadcast" do
        enricher.enrich(title)

        expect(title.reload).to have_attributes(status: "Ended", number_of_seasons: 2, number_of_episodes: 20, next_air_date: nil)
      end
    end

    context "when the next episode has no date yet" do
      let(:fixture) { "details_tv" }
      let(:title) { create(:title, :tmdb_movie, kind: "tv") }
      let(:extra) { { "next_episode_to_air" => { "air_date" => nil } } }

      it "stores no next broadcast" do
        enricher.enrich(title)

        expect(title.reload.next_air_date).to be_nil
      end
    end
  end
end
