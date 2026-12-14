module Organisms
  class SwipeDeckComponent < ViewComponent::Base
    def initialize(animes:, completed: 0)
      @animes = animes
      @completed = completed
      super()
    end

    private

    attr_reader :animes, :completed

    # The cards left to swipe plus the ones already swiped before the page loaded.
    def total
      completed + animes.size
    end

    # What a screen reader says when the card comes on screen: its place in the whole session.
    def announcement(anime, index)
      place = I18n.t("swipes.deck.announcement", position: completed + index + 1, total: total, title: anime.display_title)
      [ place, TitleSummary.new(anime).badge ].compact.join(", ")
    end
  end
end
