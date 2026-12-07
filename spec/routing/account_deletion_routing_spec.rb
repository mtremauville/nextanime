require "rails_helper"

RSpec.describe "Account deletion routing", type: :routing do
  it "routes DELETE /users to the registrations controller" do
    expect(delete: "/users").to route_to("devise/registrations#destroy")
  end
end
