# Refreshes the titles of TMDB that were not enriched for a while.
# One batch per run keeps the number of TMDB calls bounded.
class TitleSyncJob < ApplicationJob
  STALE_AFTER = 7.days
  BATCH_SIZE = 200

  queue_as :default

  def perform
    titles = Title.stale(STALE_AFTER.ago).limit(BATCH_SIZE)

    Rails.logger.info(Tmdb::EnrichmentSync.new.call(titles).to_s)
  end
end
