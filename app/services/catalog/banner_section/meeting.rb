# frozen_string_literal: true

module Catalog
  class BannerSection
    # One meeting of a section: the dates, the hours, the days, and the place.
    # Dates are Date, hours are HHMM integers (1315), and days are the keys of
    # Course::MeetingTime.day_of_weeks. A value Banner did not send, or sent
    # in a form that does not parse, is nil.
    Meeting = Data.define(:start_date, :end_date, :begin_time, :end_time, :days,
                          :building, :building_name, :room, :schedule_code) do
      # A meetingTime of the class search or of getFacultyMeetingTimes.
      # Courses::Processor builds the same shape from the meetings a student
      # uploads.
      def self.from_search(mt)
        mt = mt.to_h.stringify_keys
        new(
          start_date: parse_date(mt["startDate"] || mt["meetingStartDate"]),
          end_date: parse_date(mt["endDate"] || mt["meetingEndDate"]),
          begin_time: Hhmm.parse(mt["beginTime"]),
          end_time: Hhmm.parse(mt["endTime"]),
          days: Course::MeetingTime.day_of_weeks.keys.select { |day| BannerSection::TRUE_VALUES.include?(mt[day]) },
          building: mt["building"].to_s.strip,
          building_name: mt["buildingDescription"].to_s.strip,
          room: mt["room"].to_s.strip,
          schedule_code: (mt["meetingScheduleType"] || mt["scheduleType"]).to_s.strip.upcase.presence
        )
      end

      # Banner lists a meeting once for each instructor, sometimes with the
      # place on one copy only. Keeps one meeting for each dates, hours, and
      # days: a copy with a real room, else one with a real building.
      def self.dedupe(meetings)
        meetings.group_by(&:schedule_key).map do |_key, copies|
          copies.find { |meeting| !meeting.tbd_location? } || copies.find(&:real_building?) || copies.first
        end
      end

      # Banner sends ISO dates in some answers and 01/12/2027 in others.
      def self.parse_date(value)
        str = value.to_s.strip
        return nil if str.empty?

        str.include?("/") ? Date.strptime(str, "%m/%d/%Y") : Date.iso8601(str)
      rescue ArgumentError
        nil
      end

      # Dates, hours, and at least one day: enough for a meeting time row.
      def complete?
        start_date && end_date && begin_time && end_time && days.any?
      end

      def schedule_key
        [ start_date, end_date, begin_time, end_time, days ]
      end

      # The rule of Building#tbd? and Room#tbd?, read before the rows exist.
      # A meeting with no building has no place at all.
      def tbd_location?
        !real_building? || room_numbers.all? { |number| Room.new(number: number).tbd? }
      end

      def real_building?
        building.present? && !Building.new(abbreviation: building, name: building_name.presence || building).tbd?
      end

      # "112/114" names two rooms. A blank room is room "0".
      def room_numbers
        parts = room.split("/").map(&:strip).compact_blank
        parts.empty? ? [ Room::TBD_NUMBER ] : parts
      end

      def hours
        [ Hhmm.duration_hours(begin_time, end_time), 0 ].max.round
      end
    end
  end
end
