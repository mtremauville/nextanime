require "rails_helper"

RSpec.describe Organisms::CatalogueFiltersComponent, type: :component do
  def render_filters(params = nil, variant: :column)
    filters = CatalogueFilters.from_params(params)
    render_inline(described_class.new(action: "/catalogue", filters: filters, genres: [], variant: variant))
  end

  it "offers the kinds in a group named Type" do
    render_filters

    expect(page).to have_css("fieldset legend", text: "Type")
    expect(page).to have_css("input[type='checkbox'][name='kinds[]']", count: CatalogueFilters::KINDS.size)
    expect(page).to have_css("input[name='kinds[]'][value='movie']")
    expect(page).to have_css("input[name='kinds[]'][value='tv']")
  end

  it "checks the kinds that are asked, and only them" do
    render_filters({ kinds: %w[tv] })

    expect(page).to have_css("input[name='kinds[]'][value='tv'][checked]")
    expect(page).to have_no_css("input[name='kinds[]'][value='movie'][checked]")
  end

  it "offers the minimum ratings, starting with all of them" do
    render_filters

    expect(page.all("select[name='min_rating'] option").map(&:text))
      .to eq([ "Toutes les notes", "5/10 et plus", "6/10 et plus", "7/10 et plus", "8/10 et plus" ])
  end

  it "selects the minimum rating that is asked" do
    render_filters({ min_rating: "7" })

    expect(page).to have_select("Note minimale", selected: "7/10 et plus")
  end

  it "gives the rating of the sheet an id of its own" do
    render_filters(variant: :sheet)

    expect(page).to have_css("#sheet-filter-min-rating")
  end
end
