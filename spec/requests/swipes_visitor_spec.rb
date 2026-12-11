require "rails_helper"

RSpec.describe "Swipes as a visitor", type: :request do
  describe "GET /decouvrir" do
    it "redirects to the sign up page with a message explaining why" do
      get discover_path

      expect(response).to redirect_to(new_user_registration_path)
      expect(flash[:alert]).to eq(I18n.t("swipes.account_required"))
    end

    it "brings the person back to the chosen kind after sign up" do
      get discover_path(kind: "series")

      post user_registration_path, params: {
        user: {
          email: "visiteur@example.com",
          password: "motdepasse-solide-42",
          password_confirmation: "motdepasse-solide-42",
          privacy_policy: "1"
        }
      }

      expect(response).to redirect_to(discover_path(kind: "series"))
    end
  end

  describe "POST /swipes" do
    let(:title) { create(:title, :tmdb_movie, :with_poster) }
    let(:params) { { title_id: title.id, liked: true, position: 1, total: 24 } }

    it "refuses the request" do
      post swipes_path, params: params, as: :turbo_stream

      expect(response).to have_http_status(:unauthorized)
    end

    it "records nothing" do
      expect { post swipes_path, params: params, as: :turbo_stream }.not_to change(Swipe, :count)
    end
  end
end
