module Organisms
  # The top of the page of a film or of a series: backdrop, poster, what it is, its title and genres and,
  # when the person has a taste profile, how well it matches it.
  class TitleHeroComponent < ViewComponent::Base
    POSTER_WIDTH = 500

    renders_one :actions

    def initialize(anime:, details:, match_percent: nil, reason: nil)
      @anime = anime
      @details = details
      @match_percent = match_percent
      @reason = reason
      super()
    end

    private

    attr_reader :anime, :details, :match_percent, :reason

    def poster_url = anime.poster_url(width: POSTER_WIDTH)

    def backdrop_url = anime.backdrop_url

    def poster_alt = I18n.t("titles.show.poster_alt", title: anime.display_title)
  end
end
