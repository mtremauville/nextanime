class CalendarController < ApplicationController
  include KindFilter

  before_action :authenticate_user!

  def show
    @period = ReleasePeriod.new(from: params[:from], to: params[:to])
    @kind = requested_kind
    @calendar = ReleaseCalendar.new(country_code: current_country_code, period: @period, kind: catalogue_kind(@kind))
    @carried_period = carried_period
    @watched_title_ids = watched_title_ids
  end

  private

  # The links of the filter keep the period only when it was asked for, and could be used.
  def carried_period
    return {} unless @period.valid? && (params[:from].present? || params[:to].present?)

    { from: @period.first_day.iso8601, to: @period.last_day.iso8601 }
  end

  def watched_title_ids
    current_user.watchlist_entries.pluck(:title_id).to_set
  end
end
