require "rails_helper"

RSpec.describe "Guest database removal" do
  let(:connection) { ActiveRecord::Base.connection }

  it "no longer stores a session token on taste profiles" do
    expect(connection.column_exists?(:taste_profiles, :session_token)).to be(false)
  end

  it "requires an owner for every taste profile" do
    expect(TasteProfile.columns_hash.fetch("user_id").null).to be(false)
  end

  it "guarantees one taste profile per user with a plain unique index" do
    index = connection.indexes(:taste_profiles).find { |candidate| candidate.columns == [ "user_id" ] }

    expect(index.unique).to be(true)
    expect(index.where).to be_nil
  end
end
