# frozen_string_literal: true

module UniversityCalendar
  # Finds university calendar events: upcoming and ongoing events soonest
  # first, or past events newest first. The dashboard events page uses this
  # object.
  #
  # q matches the summary or the location, each word on its own. An unknown
  # category is ignored.
  class EventQuery
    # @return [ActiveRecord::Relation<UniversityCalendarEvent>]
    def call(past: false, category: nil, q: nil)
      # By end time, so an event in progress, such as a break, is upcoming
      # until it ends, and an event is in only one of the two lists.
      now      = Time.current
      relation = past ? UniversityCalendarEvent.where(end_time: ...now).order(start_time: :desc) : UniversityCalendarEvent.where(end_time: now..).order(:start_time)
      category = category.presence_in(UniversityCalendarEvent::CATEGORIES)
      # An event with no category shows as "Other", so the filter finds it too.
      relation = relation.where(category: category == "other" ? [ "other", nil, "" ] : category) if category
      return relation if q.blank?

      WordSearch.call(relation, q, "university_calendar_events.summary", "university_calendar_events.location")
    end
  end
end
