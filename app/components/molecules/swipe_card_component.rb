module Molecules
  class SwipeCardComponent < ViewComponent::Base
    POSTER_WIDTH = 500

    delegate :badge, :meta, :genre_labels, to: :summary

    def initialize(anime:)
      @anime = anime
      @summary = TitleSummary.new(anime)
      super()
    end

    private

    attr_reader :anime, :summary

    def poster_url = anime.poster_url(width: POSTER_WIDTH)
  end
end
