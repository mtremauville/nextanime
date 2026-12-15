module Molecules
  # A title released on a day of the calendar: its poster, its title, the kind of release
  # and what it is. It says so when the title is in the watchlist of the member.
  class ReleaseItemComponent < ViewComponent::Base
    POSTER_WIDTH = 154

    def initialize(release:, in_watchlist: false)
      @release = release
      @in_watchlist = in_watchlist
      super()
    end

    private

    attr_reader :release, :in_watchlist

    def css_class = class_names("na-airing", "na-airing--in-watchlist": in_watchlist)

    def watchlist_label = I18n.t("calendar.item.in_watchlist")

    def heading = release.title.display_title

    def poster_url = release.title.poster_url(width: POSTER_WIDTH)

    def release_label = I18n.t("calendar.release.#{release.label}")

    def badge = TitleSummary.new(release.title).badge
  end
end
