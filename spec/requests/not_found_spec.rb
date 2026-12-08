require "rails_helper"

RSpec.describe "Page not found", type: :request do
  let(:document) { Capybara.string(response.body) }

  # The test environment shows the page of debug of Rails: what a visitor gets in production is wanted here.
  around do |example|
    env_config = Rails.application.env_config
    original = env_config["action_dispatch.show_detailed_exceptions"]
    env_config["action_dispatch.show_detailed_exceptions"] = false
    example.run
  ensure
    env_config["action_dispatch.show_detailed_exceptions"] = original
  end

  [ "0", "abc" ].each do |identifier|
    it "answers a readable 404 for the title #{identifier}" do
      get title_path(identifier)

      expect(response).to have_http_status(:not_found)
      expect(document).to have_css("h1", text: "Cette page n'existe pas")
      expect(document).to have_link("Retour au catalogue", href: catalogue_path)
    end
  end

  it "is a page in French that search engines leave out" do
    get title_path("0")

    expect(document).to have_css("html[lang='fr']")
    expect(document).to have_css("meta[name='robots'][content='noindex, nofollow']", visible: :all)
  end
end
