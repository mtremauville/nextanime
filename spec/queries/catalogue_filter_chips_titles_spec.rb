require "rails_helper"

RSpec.describe CatalogueFilterChips do
  def chips_for(params)
    described_class.new(filters: CatalogueFilters.from_params(params), genres: []).call
  end

  it "gives a chip to each kind, named after the kind" do
    expect(chips_for({ kinds: %w[movie tv] }).map(&:label)).to eq(%w[Film Série])
  end

  it "gives a chip to the minimum rating" do
    expect(chips_for({ min_rating: "7" }).map(&:label)).to eq([ "Note d'au moins 7/10" ])
  end

  it "leaves the other kinds in place when a kind is removed" do
    chip = chips_for({ kinds: %w[movie tv] }).first

    expect(chip.remaining.kinds).to eq(%w[tv])
  end

  it "removes the minimum rating with its chip" do
    chip = chips_for({ min_rating: "7" }).first

    expect(chip.remaining.min_rating).to be_nil
  end
end
