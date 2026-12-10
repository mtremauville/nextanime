# Refreshes the titles of TMDB that were not enriched for a while.
# One batch per run keeps the number of TMDB calls bounded.
class TitleSyncJob < ApplicationJob
  STALE_AFTER = 7.days
  BATCH_SIZE = 200

  queue_as :default

  def perform(limit = BATCH_SIZE)
    report = Tmdb::EnrichmentSync.new.call(Title.stale(STALE_AFTER.ago).limit(limit))
    Rails.logger.info(report.to_s)

    report
  end
end
