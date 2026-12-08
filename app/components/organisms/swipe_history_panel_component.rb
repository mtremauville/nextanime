module Organisms
  # What the swipes lead to: the recommendations.
  class SwipeHistoryPanelComponent < ViewComponent::Base
    private

    def callout = I18n.t("swipes.history.callout")

    def link_label = I18n.t("swipes.history.link")

    def link_href = recommendations_path
  end
end
