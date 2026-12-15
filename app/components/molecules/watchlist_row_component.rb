module Molecules
  # One anime of the watchlist: its poster, its status and how far the member has got.
  class WatchlistRowComponent < ViewComponent::Base
    STATUS_TONES = { "plan_to_watch" => :cyan, "watching" => :magenta, "completed" => :muted }.freeze
    POSTER_WIDTH = 154

    renders_one :actions

    def initialize(entry:, platforms: [])
      @platforms = platforms
      @entry = entry
      super()
    end

    private

    attr_reader :entry

    delegate :percent, to: :entry

    def anime = entry.title

    def poster_url = anime.poster_url(width: POSTER_WIDTH)

    # A film has no episodes to count: its status tells how far the member has got.
    def film? = anime.kind_movie?

    def title = anime.display_title

    def meta = TitleSummary.new(anime).badge

    def status_tone = STATUS_TONES.fetch(entry.status)

    def status_label = I18n.t("watchlist_entries.statuses.#{entry.status}")

    def meter_label = I18n.t("watchlist_entries.row.meter_label", title: title)

    def progress_label
      key = percent ? "progress" : "progress_unknown"
      I18n.t("watchlist_entries.row.#{key}", seen: entry.progress, total: entry.total_episodes)
    end
  end
end
