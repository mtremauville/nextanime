require "rails_helper"

RSpec.describe "Content security policy", type: :request do
  let(:policy) { response.headers["Content-Security-Policy"] }
  let(:nonce) { policy[/'nonce-([^']+)'/, 1] }

  before { get catalogue_path }

  it "is sent with every page" do
    expect(policy).to be_present
  end

  it "only runs the scripts of the app, with a nonce" do
    expect(policy).to match(/script-src 'self' 'nonce-[^']+'/)
  end

  it "allows the Google fonts the layout asks for" do
    expect(policy).to include("style-src 'self' https://fonts.googleapis.com")
    expect(policy).to include("font-src 'self' https://fonts.gstatic.com data:")
  end

  it "allows the images of the app: the posters and the logos of TMDB, and nothing from AniList" do
    image_sources = policy[/img-src [^;]*/].split
    logo_host = URI(StreamingPlatform::LOGO_BASE_URL).host

    expect(image_sources).to include("'self'", "https://#{logo_host}")
    expect(image_sources).not_to include("https://s4.anilist.co")
  end

  it "does not allow the images of every https site" do
    image_sources = policy[/img-src [^;]*/].split

    expect(image_sources).not_to include("https:")
  end

  it "forbids plug-ins, framing and a changed base address" do
    expect(policy).to include("object-src 'none'")
    expect(policy).to include("frame-ancestors 'none'")
    expect(policy).to include("base-uri 'self'")
  end

  it "keeps the form submissions on the site" do
    expect(policy).to include("form-action 'self'")
  end

  it "gives the importmap script the nonce of the policy" do
    expect(nonce).to be_present
    expect(Capybara.string(response.body)).to have_css("script[type='importmap'][nonce='#{nonce}']", visible: :all)
  end

  it "keeps the same nonce during the whole session, so that Turbo visits stay valid" do
    first_nonce = nonce
    get catalogue_path

    expect(first_nonce).to be_present
    expect(response.headers["Content-Security-Policy"][/'nonce-([^']+)'/, 1]).to eq(first_nonce)
  end

  it "gives the styles the same nonce, so that the Turbo progress bar is allowed" do
    expect(policy).to match(/style-src 'self' https:\/\/fonts\.googleapis\.com 'nonce-#{Regexp.escape(nonce)}'/)
  end

  it "exposes the nonce to Turbo through the csp-nonce meta tag" do
    expect(Capybara.string(response.body)).to have_css("meta[name='csp-nonce'][content='#{nonce}']", visible: :all)
  end

  it "is enforced, not only reported" do
    expect(response.headers["Content-Security-Policy-Report-Only"]).to be_nil
  end
end
