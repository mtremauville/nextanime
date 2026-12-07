module Molecules
  # The end of the deck: the swipes lead to the recommendations. The end of a swipe session also
  # offers to start another one.
  class DeckFinishedComponent < ViewComponent::Base
    def initialize(new_session_href: nil)
      @new_session_href = new_session_href
      super()
    end

    private

    attr_reader :new_session_href

    def title
      I18n.t(new_session_href ? "swipes.finished.session_title" : "swipes.finished.title")
    end

    def text = I18n.t("swipes.finished.text")

    def link_label = I18n.t("swipes.finished.link")

    def link_href = recommendations_path
  end
end
