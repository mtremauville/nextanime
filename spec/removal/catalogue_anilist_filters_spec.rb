require "rails_helper"

# The catalogue no longer filters by format, status or season: they were AniList columns.
# TMDB gives a kind, a year of release and a rating instead.
RSpec.describe "The AniList filters of the catalogue", type: :component do
  it "are no longer part of the filters" do
    expect(CatalogueFilters.members).not_to include(:formats, :statuses, :season)
  end

  it "no longer have their choices" do
    %i[FORMATS STATUSES SEASONS].each do |name|
      expect(CatalogueFilters.const_defined?(name, false)).to be(false)
    end
  end

  it "are no longer offered by the form" do
    filters = CatalogueFilters.from_params(nil)
    render_inline(Organisms::CatalogueFiltersComponent.new(action: "/catalogue", filters: filters, genres: []))

    expect(page).to have_no_css("input[name='formats[]'], input[name='statuses[]'], select[name='season']")
  end

  it "no longer have their labels" do
    %w[format status season all_seasons statuses].each do |key|
      expect(I18n.exists?("catalogue.filters.#{key}", :fr)).to be(false)
    end
  end
end
