require "rails_helper"

# The guest mode is gone: swiping, like everything that keeps a taste profile, needs an account.
RSpec.describe "Removal of the guest access", type: :request do
  describe "what a visitor can no longer do" do
    it "is sent to the sign in page when opening the deck" do
      get discover_path

      expect(response).to redirect_to(new_user_session_path)
    end

    it "is sent to the sign in page when swiping, and nothing is recorded" do
      title = create(:title)

      expect { post swipes_path, params: { title_id: title.id, liked: true } }.not_to change(Swipe, :count)
      expect(response).to redirect_to(new_user_session_path)
    end
  end

  describe "the mechanism of the guest profile" do
    %i[for_session attach_session_profile merge_session_profile].each do |method|
      it "no longer has TasteProfile.#{method}" do
        expect(TasteProfile).not_to respond_to(method)
      end
    end

    it "no longer has TasteProfile#absorb" do
      expect(TasteProfile.method_defined?(:absorb)).to be(false)
    end

    it "no longer keeps a cookie for the profile of a visitor" do
      expect(CurrentTasteProfile.const_defined?(:SESSION_COOKIE)).to be(false)
    end

    %w[Users::SessionsController Users::RegistrationsController].each do |name|
      it "no longer has #{name}, which only merged the profile of a guest" do
        expect(Object.const_defined?(name)).to be(false)
      end
    end
  end
end
