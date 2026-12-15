module Organisms
  # The button of a watchlist row that asks for a confirmation before removing the entry.
  class WatchlistRemovalComponent < ViewComponent::Base
    def initialize(entry:, status: nil)
      @entry = entry
      @status = status
      super()
    end

    private

    attr_reader :entry, :status

    def modal_id = "remove-entry-#{entry.id}"

    def confirm_url = watchlist_entry_path(entry, status: status)

    def anime_title = entry.title.display_title

    def title = translate(:title, title: anime_title)

    def trigger_aria_label = translate(:trigger, title: anime_title)

    def warning = [ progress_lost, translate(:come_back) ].compact.join(" ")

    # Nothing is lost when no episode has been watched yet, and a film has no episode to count.
    def progress_lost
      return if entry.progress.zero? || entry.title.kind_movie?
      return translate(:progress_lost_unknown, seen: entry.progress) unless total_known?

      translate(:progress_lost, seen: entry.progress, total: entry.total_episodes)
    end

    def total_known? = entry.percent.present?

    def translate(key, **values) = I18n.t("watchlist_entries.removal.#{key}", **values)
  end
end
