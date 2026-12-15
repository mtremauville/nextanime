module Organisms
  # Chooses the period of the calendar: two dates and a button, sent with GET so that the address
  # can be shared. It says why a period was not used, and always shows the period that is shown.
  class PeriodFormComponent < ViewComponent::Base
    def initialize(period:, kind: nil)
      @period = period
      @kind = kind
      super()
    end

    private

    attr_reader :period, :kind

    def invalid? = !period.valid?

    def error_message
      return if period.valid?

      I18n.t("calendar.period.errors.#{period.error}", max: ReleasePeriod::MAX_LENGTH, days: ReleasePeriod::DEFAULT_LENGTH)
    end
  end
end
