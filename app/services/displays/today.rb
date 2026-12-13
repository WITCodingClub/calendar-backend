# frozen_string_literal: true

module Displays
  # The class day of one person for GET /display/today (docs/display-feed.md):
  # the meetings of today and tomorrow, the reason a day has no classes, the
  # upcoming final exams, and the term that covers today.
  #
  # A meeting does not happen on a day with no classes (a holiday, a study day,
  # or the finals period), as in BusyBlocks::MeetingSource. All-day and
  # asynchronous sections have no time of day, so a display does not show them.
  class Today
    MAX_FINALS = 4

    def initialize(user, now: Time.current)
      @user = user
      @now  = now.in_time_zone
      @date = @now.to_date
    end

    def payload
      tomorrow = @date + 1
      reasons  = no_class_reasons(@date, tomorrow)

      Payload.new(
        now:             @now,
        today:           reasons.key?(@date) ? [] : meetings_on(@date),
        tomorrow:        reasons.key?(tomorrow) ? [] : meetings_on(tomorrow),
        today_reason:    reasons[@date],
        tomorrow_reason: reasons[tomorrow],
        finals:          finals,
        term:            term
      ).as_json
    end

    private

    def meetings_on(date)
      times = Course::MeetingTime
              .joins(course: :enrollments)
              .where(enrollments: { user_id: @user.id })
              .where(courses: { status: "active" })
              .where(day_of_week: date.wday)
              .where(start_date: ..date.in_time_zone.end_of_day)
              .where(end_date: date.in_time_zone.beginning_of_day..)
              .where.not(begin_time: Course::MeetingTime::ALL_DAY_BEGIN, end_time: Course::MeetingTime::ALL_DAY_END)
              .includes(rooms: :building, course: :faculties)
              .distinct

      # One meeting for each course and hours. A TBD row can sit next to the
      # real one (Course#filtered_meeting_times), and the real one wins.
      times.group_by { |mt| [ mt.course_id, mt.begin_time, mt.end_time ] }.map do |_key, group|
        meeting(group.find { |mt| !mt.tbd_location? } || group.first)
      end
    end

    def meeting(meeting_time)
      course = meeting_time.course
      Meeting.new(
        course:     CourseCode.format(course.prefix, course.course_number),
        title:      course.title,
        type:       meeting_time.meeting_schedule_type.to_s.titleize,
        begin_time: meeting_time.begin_time,
        end_time:   meeting_time.end_time,
        location:   meeting_time.building_room,
        instructor: instructor(course)
      )
    end

    # "A. Smith", from the first faculty in Banner order.
    def instructor(course)
      faculty = course.faculties.first
      return nil unless faculty

      [ faculty.first_name.to_s.first.presence&.then { |initial| "#{initial}." }, faculty.last_name ].compact.join(" ")
    end

    # { date => summary } of the days in the range with no classes.
    def no_class_reasons(from, to)
      dates = UniversityCalendarEvent.no_class_dates_between(from, to).to_set
      return {} if dates.empty?

      events = UniversityCalendarEvent.where(category: UniversityCalendarEvent::NO_CLASS_CATEGORIES)
                                      .where(start_time: ..to.in_time_zone.end_of_day)
                                      .where(end_time: from.in_time_zone.beginning_of_day..)
                                      .order(:start_time)
      dates.index_with do |date|
        events.find { |event| date.between?(event.start_time.in_time_zone.to_date, event.end_time.in_time_zone.to_date) }&.summary
      end
    end

    def finals
      FinalExam
        .where(course_id: @user.enrollments.select(:course_id))
        .where(exam_date: @date..)
        .includes(:course)
        .order(:exam_date, :start_time)
        .limit(MAX_FINALS)
        .map do |exam|
          course = exam.course
          Payload::Final.new(course: CourseCode.format(course.prefix, course.course_number), title: course.title,
                             date: exam.exam_date, begin_time: exam.start_time, end_time: exam.end_time,
                             location: exam.location)
        end
    end

    # The term whose dates cover today, or Term.current between terms.
    def term
      term = Term.where(start_date: ..@date, end_date: @date..).order(:start_date).last || Term.current
      return nil unless term&.start_date && term.end_date

      Payload::TermInfo.new(name: term.name, start_date: term.start_date, end_date: term.end_date)
    end
  end
end
