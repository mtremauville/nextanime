require "rails_helper"

RSpec.describe "Guest interface removal", type: :request do
  it "no longer defines the guest banner component" do
    expect(Object.const_defined?("Molecules::GuestBannerComponent")).to be(false)
  end

  it "no longer defines the guest access component" do
    expect(Object.const_defined?("Molecules::GuestAccessComponent")).to be(false)
  end

  {
    "home" => :root_path,
    "sign in" => :new_user_session_path,
    "sign up" => :new_user_registration_path,
    "privacy policy" => :privacy_policy_path
  }.each do |page_name, route_helper|
    it "does not offer to use the app without an account on the #{page_name} page" do
      get public_send(route_helper)

      expect(response.body).not_to match(/sans compte|mode invité/i)
    end
  end
end
