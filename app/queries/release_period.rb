# The days the calendar looks at, read from the parameters of the page.
# A period that cannot be used is replaced by the default one, and says why.
class ReleasePeriod
  DEFAULT_LENGTH = 7
  MAX_LENGTH = 92

  UnreadableDate = Class.new(StandardError)

  attr_reader :first_day, :last_day, :error

  def initialize(from: nil, to: nil, today: Date.current)
    @first_day, @last_day = requested_days(from, to, today)
    @error = problem_with_requested_days
    @first_day, @last_day = default_days(today) if error
  rescue UnreadableDate
    @error = :unreadable_date
    @first_day, @last_day = default_days(today)
  end

  def valid? = error.nil?

  def length = (last_day - first_day).to_i + 1

  def dates = first_day..last_day

  private

  def requested_days(from, to, today)
    first = read(from) || today
    [ first, read(to) || first + DEFAULT_LENGTH - 1 ]
  end

  def read(value)
    return if value.blank?

    Date.iso8601(value.to_s)
  rescue Date::Error
    raise UnreadableDate
  end

  def problem_with_requested_days
    return :ends_before_start if last_day < first_day

    :too_long if length > MAX_LENGTH
  end

  def default_days(today) = [ today, today + DEFAULT_LENGTH - 1 ]
end
