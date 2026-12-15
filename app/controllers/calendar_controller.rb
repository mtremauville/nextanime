class CalendarController < ApplicationController
  before_action :authenticate_user!

  def show
    @calendar = ReleaseCalendar.new(country_code: current_country_code)
    @watched_title_ids = watched_title_ids
  end

  private

  def watched_title_ids
    current_user.watchlist_entries.pluck(:title_id).to_set
  end
end
