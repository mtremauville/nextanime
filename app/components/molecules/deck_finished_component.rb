module Molecules
  # The end of the deck: the swipes lead to the recommendations. The end of a swipe session also
  # offers to start another one.
  class DeckFinishedComponent < ViewComponent::Base
    # `focus_on_render` is for the answer of a swipe: the card that had the focus is gone, so the
    # title takes it. A page that loads on a finished deck keeps the focus where it starts.
    def initialize(new_session_href: nil, focus_on_render: false)
      @new_session_href = new_session_href
      @focus_on_render = focus_on_render
      super()
    end

    private

    attr_reader :new_session_href, :focus_on_render

    def title
      I18n.t(new_session_href ? "swipes.finished.session_title" : "swipes.finished.title")
    end

    def title_attributes
      return {} unless focus_on_render

      { tabindex: -1, data: { controller: "focus-on-connect" } }
    end

    def text = I18n.t("swipes.finished.text")

    def link_label = I18n.t("swipes.finished.link")

    def link_href = recommendations_path
  end
end
