module Organisms
  # The recommendations as a grid of poster cards, in the order they come.
  # It makes no query: the genres and the studio of each anime are loaded beforehand, as are the platforms.
  class RecommendationGridComponent < ViewComponent::Base
    def initialize(recommendations:, explainer: nil, platforms_by_title: {})
      @recommendations = recommendations
      @explainer = explainer
      @platforms_by_title = platforms_by_title
      super()
    end

    private

    attr_reader :recommendations, :explainer, :platforms_by_title

    def summary_for(anime) = TitleSummary.new(anime)
  end
end
