require "rails_helper"

RSpec.describe "Swipes focus after the last card", type: :request do
  let(:title) { create(:title, :tmdb_movie, :with_poster) }
  let(:turbo_stream_accept) { { "Accept" => "text/vnd.turbo-stream.html" } }
  let(:focus_marker) { 'data-controller="focus-on-connect"' }

  before { sign_in create(:user) }

  it "asks the end of the deck to take the focus" do
    post swipes_path, params: { title_id: title.id, liked: true, position: 4, total: 3 }, headers: turbo_stream_accept

    expect(response.body).to include(focus_marker)
  end

  it "asks nothing of the focus while the deck goes on" do
    post swipes_path, params: { title_id: title.id, liked: true, position: 2, total: 3 }, headers: turbo_stream_accept

    expect(response.body).not_to include(focus_marker)
  end
end
