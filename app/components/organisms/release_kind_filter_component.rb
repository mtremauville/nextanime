module Organisms
  # The choice between all the releases, the films and the series, with how many there are.
  # Its links keep the period that is shown.
  class ReleaseKindFilterComponent < ViewComponent::Base
    CHOICES = { nil => :all, "movies" => :movies, "series" => :series }.freeze

    def initialize(kind:, carried:, count:)
      @kind = kind
      @carried = carried
      @count = count
      super()
    end

    private

    attr_reader :kind, :carried, :count

    def choices
      CHOICES.map do |value, key|
        { label: I18n.t("calendar.filter.#{key}"), href: calendar_path(**carried, kind: value), current: value == kind }
      end
    end
  end
end
