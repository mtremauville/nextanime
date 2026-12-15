require "rails_helper"

RSpec.describe "The sources named by the privacy policy", type: :request do
  let(:html) { Capybara.string(response.body) }

  before { get privacy_policy_path }

  it "names TMDB as the source of the catalogue, the posters and the availabilities" do
    expect(html).to have_text("Le catalogue, les affiches, la disponibilité en streaming et les logos des plateformes viennent de TMDB.")
  end

  it "does not name AniList any more" do
    expect(response.body).not_to match(/anilist/i)
  end
end
