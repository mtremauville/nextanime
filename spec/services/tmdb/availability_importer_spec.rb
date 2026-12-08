require "rails_helper"

RSpec.describe Tmdb::AvailabilityImporter do
  subject(:importer) { described_class.new }

  let(:providers) { JSON.parse(file_fixture("tmdb/watch_providers.json").read).fetch("results") }
  let(:title) { create(:title) }

  def offers
    title.streaming_availabilities.includes(:streaming_platform).map do |availability|
      [ availability.country_code, availability.streaming_platform.name, availability.offer_type ]
    end
  end

  def provider(id, name)
    { "provider_id" => id, "provider_name" => name, "logo_path" => "/logo.jpg", "display_priority" => 1 }
  end

  describe "#replace_offers" do
    it "stores the offers by country, the purchases included" do
      importer.replace_offers(title, providers)

      expect(offers).to contain_exactly(
        %w[FR Crunchyroll flatrate], %w[FR ADN flatrate], %w[US Crunchyroll flatrate], [ "US", "Apple TV", "buy" ]
      )
    end

    it "ignores the countries that are not supported" do
      importer.replace_offers(title, providers.merge("JP" => { "flatrate" => [ provider(283, "Crunchyroll") ] }))

      expect(title.streaming_availabilities.pluck(:country_code)).not_to include("JP")
    end

    it "keeps the free, the ad-supported and the rental offers" do
      importer.replace_offers(
        title,
        "FR" => { "free" => [ provider(73, "Tubi TV") ], "ads" => [ provider(300, "Pluto TV") ], "rent" => [ provider(2, "Apple TV") ] }
      )

      expect(offers).to contain_exactly(%w[FR Tubi\ TV free], [ "FR", "Pluto TV", "ads" ], [ "FR", "Apple TV", "rent" ])
    end

    it "stores the rental and the purchase of a title on a platform as two offers" do
      importer.replace_offers(
        title,
        "FR" => { "rent" => [ provider(2, "Apple TV") ], "buy" => [ provider(2, "Apple TV") ] }
      )

      expect(offers).to contain_exactly([ "FR", "Apple TV", "rent" ], [ "FR", "Apple TV", "buy" ])
    end

    it "brings the variants of a platform back to the platform" do
      importer.replace_offers(
        title,
        "FR" => { "flatrate" => [ provider(8, "Netflix"), provider(1796, "Netflix Standard with Ads") ] }
      )

      expect(offers).to eq([ %w[FR Netflix flatrate] ])
      expect(StreamingPlatform.where(slug: "netflix").count).to eq(1)
    end

    it "reuses the platform that already exists" do
      platform = create(:streaming_platform, name: "Crunchyroll", slug: "crunchyroll")

      importer.replace_offers(title, providers)

      expect(StreamingPlatform.where(slug: "crunchyroll")).to contain_exactly(platform)
      expect(platform.reload.tmdb_provider_id).to eq(283)
    end

    it "creates the platform that did not exist" do
      importer.replace_offers(title, providers)

      expect(StreamingPlatform.find_by(slug: "adn")).to have_attributes(name: "ADN", tmdb_provider_id: 415)
    end

    it "does not take the id of a variant for the id of the platform" do
      importer.replace_offers(title, "FR" => { "flatrate" => [ provider(1796, "Netflix Standard with Ads") ] })

      expect(StreamingPlatform.find_by(slug: "netflix").tmdb_provider_id).to be_nil
    end

    it "does not duplicate the offers when they are replaced again" do
      importer.replace_offers(title, providers)

      expect { importer.replace_offers(title, providers) }.not_to change(StreamingAvailability, :count)
    end

    it "drops the offers that TMDB no longer lists" do
      importer.replace_offers(title, providers)

      importer.replace_offers(title, providers.slice("US"))

      expect(offers).to match_array([ %w[US Crunchyroll flatrate], %w[US Apple\ TV buy] ])
    end

    it "stores the logo of the platform" do
      importer.replace_offers(title, providers)

      expect(StreamingPlatform.find_by!(slug: "crunchyroll").logo_path).to eq("/crunchyroll.jpg")
    end

    it "refreshes the logo that TMDB has changed" do
      create(:streaming_platform, name: "Crunchyroll", slug: "crunchyroll", tmdb_provider_id: 283, logo_path: "/old.jpg")

      importer.replace_offers(title, providers)

      expect(StreamingPlatform.find_by!(slug: "crunchyroll").logo_path).to eq("/crunchyroll.jpg")
    end

    it "does not take the logo of a variant of a platform" do
      variant = provider(1, "Netflix Standard with Ads").merge("logo_path" => "/variant.jpg")

      importer.replace_offers(title, "FR" => { "flatrate" => [ variant ] })

      expect(StreamingPlatform.find_by!(slug: "netflix").logo_path).to be_nil
    end

    it "gives back the watch pages by country" do
      links = importer.replace_offers(title, providers)

      expect(links).to include("FR" => "https://www.themoviedb.org/tv/209867/watch?locale=FR")
    end

    it "ignores the watch page of a country that is not supported" do
      links = importer.replace_offers(
        title,
        providers.merge("JP" => { "link" => "https://www.themoviedb.org/tv/209867/watch?locale=JP" })
      )

      expect(links).not_to have_key("JP")
    end
  end
end
