class CalendarController < ApplicationController
  before_action :authenticate_user!

  def show
    @period = ReleasePeriod.new(from: params[:from], to: params[:to])
    @calendar = ReleaseCalendar.new(country_code: current_country_code, period: @period)
    @watched_title_ids = watched_title_ids
  end

  private

  def watched_title_ids
    current_user.watchlist_entries.pluck(:title_id).to_set
  end
end
