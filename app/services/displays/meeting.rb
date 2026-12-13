# frozen_string_literal: true

module Displays
  # One class meeting on one date, as a display shows it. +begin_time+ and
  # +end_time+ are HHMM integers in the app time zone.
  Meeting = Data.define(:course, :title, :type, :begin_time, :end_time, :location, :instructor) do
    def starts_at(date) = Hhmm.on(date, begin_time)
    def ends_at(date)   = Hhmm.on(date, end_time)

    def as_json(*)
      {
        course:     course,
        title:      title,
        type:       type,
        start:      Hhmm.format_12h(begin_time),
        end:        Hhmm.format_12h(end_time),
        location:   location,
        instructor: instructor
      }
    end
  end
end
