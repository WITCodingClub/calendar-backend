# frozen_string_literal: true

module Displays
  # Builds the JSON of GET /display/today from the facts of one day
  # (docs/display-feed.md). Displays::Today gives it a person's facts and
  # Displays::Demo gives it fixed ones, so both answers have the same shape.
  #
  # Every time is a label in the app time zone (America/New_York), so the
  # display template does no date math. The server sets the mode:
  #
  # - no_class: today has no class meetings.
  # - now_next: until the last class of today ends.
  # - tomorrow: after that.
  class Payload
    VERSION = 1

    # One final exam, as a display shows it.
    Final = Data.define(:course, :title, :date, :begin_time, :end_time, :location)

    # The term that covers today.
    TermInfo = Data.define(:name, :start_date, :end_date)

    def initialize(now:, today:, tomorrow:, today_reason: nil, tomorrow_reason: nil, finals: [], term: nil, demo: false)
      @now             = now
      @date            = now.to_date
      @today           = today.sort_by(&:begin_time)
      @tomorrow        = tomorrow.sort_by(&:begin_time)
      @today_reason    = today_reason
      @tomorrow_reason = tomorrow_reason
      @finals          = finals
      @term            = term
      @demo            = demo
    end

    def as_json(*)
      current = @today.find { |meeting| meeting.starts_at(@date) <= @now && @now < meeting.ends_at(@date) }
      upcoming = @today.find { |meeting| meeting.starts_at(@date) > @now }

      {
        version:         VERSION,
        demo:            @demo,
        mode:            mode,
        updated_label:   time_label(@now),
        date_label:      @date.strftime("%A, %b %-d"),
        no_class_reason: @today.empty? ? @today_reason : nil,
        now:             current&.as_json,
        next:            upcoming && upcoming.as_json.merge(starts_in_label: starts_in_label(upcoming)),
        today:           @today.map { |meeting| meeting.as_json.merge(status: status(meeting, upcoming)) },
        tomorrow:        tomorrow_json,
        finals:          @finals.map { |final| final_json(final) },
        term:            term_json
      }
    end

    private

    def mode
      return "no_class" if @today.empty?

      @now < @today.map { |meeting| meeting.ends_at(@date) }.max ? "now_next" : "tomorrow"
    end

    def status(meeting, upcoming)
      if @now >= meeting.ends_at(@date) then "done"
      elsif @now >= meeting.starts_at(@date) then "now"
      elsif meeting.equal?(upcoming) then "next"
      else "later"
      end
    end

    def starts_in_label(meeting)
      minutes = ((meeting.starts_at(@date) - @now) / 60).ceil
      hours, rest = minutes.divmod(60)
      return "in #{minutes} min" if hours.zero?
      return "in #{hours} hr" if rest.zero?

      "in #{hours} hr #{rest} min"
    end

    def tomorrow_json
      {
        date_label:      (@date + 1).strftime("%A, %b %-d"),
        count:           @tomorrow.size,
        first:           @tomorrow.first&.as_json,
        no_class_reason: @tomorrow.empty? ? @tomorrow_reason : nil
      }
    end

    def final_json(final)
      {
        course:     final.course,
        title:      final.title,
        date_label: final.date.strftime("%a, %b %-d"),
        time:       "#{Hhmm.format_12h(final.begin_time)} - #{Hhmm.format_12h(final.end_time)}",
        location:   final.location,
        days_until: (final.date - @date).to_i
      }
    end

    # Weeks start on Monday. Week 1 holds the first day of the term. Before the
    # term starts or after its classes end (finals week, a break), the label
    # gives that state, not a week number.
    def term_json
      return nil unless @term

      {
        name:       @term.name,
        week_label: week_label,
        ends_label: @term.end_date.strftime("%b %-d")
      }
    end

    def week_label
      return "Starts #{@term.start_date.strftime('%b %-d')}" if @date < @term.start_date
      return "Classes ended" if @date > @term.end_date

      first_monday = @term.start_date.beginning_of_week
      "Week #{week_of(@date, first_monday)} of #{week_of(@term.end_date, first_monday)}"
    end

    def week_of(date, first_monday) = ((date.beginning_of_week - first_monday).to_i / 7) + 1

    def time_label(time) = time.strftime("%-l:%M %p")
  end
end
