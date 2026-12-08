require "rails_helper"

RSpec.describe Molecules::PlatformRowComponent, type: :component do
  let(:platform) { create(:streaming_platform, name: "Apple TV", slug: "apple-tv") }

  it "names a rental and a purchase" do
    render_inline(described_class.new(platform: platform, offer_types: %w[rent buy]))

    expect(page).to have_css(".na-platform-row__offer", text: "Location · Achat")
  end

  it "names a subscription before a rental" do
    render_inline(described_class.new(platform: platform, offer_types: %w[flatrate rent]))

    expect(page).to have_css(".na-platform-row__offer", text: "Abonnement · Location")
  end
end
