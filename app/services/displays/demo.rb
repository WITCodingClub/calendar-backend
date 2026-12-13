# frozen_string_literal: true

module Displays
  # Fixed demo data for GET /display/today with no token. A TRMNL recipe shows
  # it before its owner adds a token, and the recipe's preview image shows it.
  # The courses and the people are made up.
  #
  # The class times are set around the time of the request, so during class
  # hours the demo shows a class now and a class next.
  module Demo
    module_function

    def payload(now: Time.current)
      now   = now.in_time_zone
      date  = now.to_date
      # The first class starts at the top of this hour, so it is on now.
      # Outside class hours, the classes start at 8:00 AM.
      start = now.hour * 100
      start = 800 unless start.between?(800, 1700)

      Payload.new(
        now:      now,
        today:    [
          meeting("COMP 2350", "Data Structures", "Lecture", start, start + 115, "WENTW 212", "A. Rivera"),
          meeting("MATH 2860", "Linear Algebra", "Lecture", start + 300, start + 415, "BEATT 104", "J. Chen")
        ],
        tomorrow: [ meeting("COMP 2650", "Computer Networks", "Laboratory", 900, 1050, "DOBBS 301", "S. Patel") ],
        finals:   [
          Payload::Final.new(course: "COMP 2350", title: "Data Structures", date: date + 10,
                             begin_time: 800, end_time: 1000, location: "WENTW 212"),
          Payload::Final.new(course: "MATH 2860", title: "Linear Algebra", date: date + 12,
                             begin_time: 1030, end_time: 1230, location: "BEATT 104")
        ],
        term:     Payload::TermInfo.new(name: "Demo Term", start_date: date - 70, end_date: date + 30),
        demo:     true
      ).as_json
    end

    def meeting(course, title, type, begin_time, end_time, location, instructor)
      Meeting.new(course:, title:, type:, begin_time:, end_time:, location:, instructor:)
    end
  end
end
