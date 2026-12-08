require "rails_helper"

RSpec.describe "Sessions routing", type: :routing do
  it "routes POST /users/sign_in to the sessions controller" do
    expect(post: "/users/sign_in").to route_to("devise/sessions#create")
  end

  it "routes the sign in form on GET /users/sign_in to the sessions controller" do
    expect(get: "/users/sign_in").to route_to("devise/sessions#new")
  end

  it "routes the sign out on DELETE /users/sign_out to the sessions controller" do
    expect(delete: "/users/sign_out").to route_to("devise/sessions#destroy")
  end
end
