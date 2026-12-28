# frozen_string_literal: true

module UniversityCalendar
  # Imports the 25Live ICS feed into university_calendar_events.
  class IcsImport < ApplicationService
    class FetchError < StandardError; end

    ICS_FEED_URL = "https://25livepub.collegenet.com/calendars/wit-main-events-calendar.ics"

    def self.backfill_url(start_date, end_date)
      "#{ICS_FEED_URL}?startdt=#{start_date.to_date}&enddt=#{end_date.to_date}"
    end

    attr_reader :ics_url

    def initialize(ics_url: ICS_FEED_URL)
      @ics_url = ics_url
      all_terms = Term.all.to_a
      @term_cache = all_terms.index_by(&:uid)
      @terms_with_dates = all_terms.select { |t| t.start_date && t.end_date }
      @term_by_date_cache = {}
    end

    def call
      Rails.logger.info("Fetching university calendar from: #{ics_url}")

      ics_content = fetch_ics_content
      events = parse_ics_events(ics_content)
      results = process_events(events)

      Rails.logger.info("University calendar sync complete: #{results}")
      results
    end

    private

    def fetch_ics_content
      url = ics_url.sub(%r{\Awebcal://}, "https://")
      body = HttpFetcher.new(allowed_hosts: [ URI(url).host ], error: FetchError).get(url)
      raise FetchError, "GET #{url}: HTTP 404" if body.nil?

      body.force_encoding(Encoding::UTF_8)
    end

    def parse_ics_events(ics_content)
      calendars = Icalendar::Calendar.parse(ics_content)
      return [] if calendars.empty?

      calendars.first.events
    end

    def process_events(ics_events)
      stats = { created: 0, updated: 0, unchanged: 0, merged: 0, cancelled: 0, errors: [], changed_categories: Set.new }

      event_attrs_list = []
      cancelled_uids   = []

      ics_events.each do |ics_event|
        if ics_event.status&.to_s&.upcase == "CANCELLED"
          cancelled_uids << ics_event.uid.to_s
          next
        end

        attrs = build_event_attributes(ics_event)
        event_attrs_list << attrs if attrs
      rescue => e
        stats[:errors] << "Error processing event #{ics_event.uid}: #{e.message}"
        Rails.error.report(e, handled: true, context: { ics_uid: ics_event.uid.to_s })
      end

      preload_existing_events

      cancel_events(cancelled_uids, stats)

      @feed_uids    = event_attrs_list.to_set { |attrs| attrs[:ics_uid] }
      @saved_events = Set.new
      merged_events = merge_consecutive_events(event_attrs_list)
      stats[:merged] = event_attrs_list.size - merged_events.size if event_attrs_list.size > merged_events.size

      merged_events.each do |attrs|
        save_event(attrs, stats)
      rescue => e
        stats[:errors] << "Error saving event #{attrs[:ics_uid]}: #{e.message}"
        Rails.error.report(e, handled: true, context: { ics_uid: attrs[:ics_uid] })
      end

      stats[:changed_categories] = stats[:changed_categories].to_a
      stats
    end

    def preload_existing_events
      all_events = UniversityCalendarEvent.all.to_a
      @existing_events_by_uid = all_events.index_by(&:ics_uid)
      @existing_events_by_content = all_events.group_by do |e|
        [ e.summary, e.start_time, e.end_time, e.category ]
      end
    end

    def cancel_events(uids, stats)
      return if uids.empty?

      uids.each do |uid|
        # A merged event keeps only its first feed uid, so only a cancel of
        # that day removes it.
        event = @existing_events_by_uid[uid] ||
                @existing_events_by_uid.each_value.find { |stored| MergedUid.root(stored.ics_uid) == uid }
        next unless event

        Rails.logger.info("Removing CANCELLED ICS event: #{event.summary} (#{uid} -> #{event.ics_uid})")
        stats[:changed_categories] << event.category if event.category.present?
        event.destroy
        @existing_events_by_uid.delete(event.ics_uid)
        stats[:cancelled] += 1
      end
    end

    def build_event_attributes(ics_event)
      return nil if ics_event.dtstart.nil?

      raw_custom_fields = extract_custom_fields(ics_event)
      organization  = decode_html_entities(raw_custom_fields["Organization"])
      academic_term = decode_html_entities(raw_custom_fields["Academic Term"])
      event_type    = decode_html_entities(raw_custom_fields["Event Type"])
      event_name    = decode_html_entities(raw_custom_fields["Event Name"])

      # The ICS SUMMARY carries the full event title; the "Event Name" custom field
      # is a truncated SingleLine value, so prefer SUMMARY and fall back to it.
      summary     = decode_html_entities(ics_event.summary.to_s).presence || event_name.presence
      location    = decode_html_entities(ics_event.location&.to_s)
      start_time  = parse_ics_time(ics_event.dtstart)
      end_time    = parse_ics_time(ics_event.dtend || ics_event.dtstart)
      description = clean_description(ics_event.description&.to_s)
      # The feed builds "Event Name:" from the truncated custom field; rewrite that
      # line with the full SUMMARY so the description shows the complete title too.
      if description.present? && summary.present?
        description = description.sub(/\AEvent Name:.*/, "Event Name: #{summary}")
      end
      category    = Category.infer(summary, event_type)
      is_all_day  = UniversityCalendarEvent.all_day_category?(category) || all_day_event?(ics_event)

      if is_all_day
        last_day   = end_time.to_date
        # A DATE value for DTEND is exclusive (RFC 5545), so the event ends the day before.
        last_day  -= 1 if date_value?(ics_event.dtend) && last_day > start_time.to_date
        start_time = start_time.beginning_of_day
        end_time   = last_day.end_of_day
      end

      {
        ics_uid:        ics_event.uid.to_s,
        summary:        summary,
        description:    description,
        location:       location,
        start_time:     start_time,
        end_time:       end_time,
        all_day:        is_all_day,
        recurrence:     extract_recurrence(ics_event),
        category:       category,
        organization:   organization,
        academic_term:  academic_term,
        event_type_raw: event_type
      }
    end

    def merge_consecutive_events(event_attrs_list)
      grouped = event_attrs_list.group_by do |attrs|
        if attrs[:all_day]
          [ normalize_title(attrs[:summary]), attrs[:category], attrs[:academic_term] ]
        else
          [ :no_merge, attrs[:ics_uid] ]
        end
      end

      merged_results = []

      grouped.each do |key, events|
        if key.first == :no_merge || events.size == 1
          merged_results.concat(events)
        else
          sorted = events.sort_by { |e| e[:start_time] }
          merged_results.concat(merge_consecutive_group(sorted))
        end
      end

      merged_results
    end

    def merge_consecutive_group(sorted_events)
      result  = []
      current = sorted_events.first.merge(merged_uids: [ sorted_events.first[:ics_uid] ])

      sorted_events[1..].each do |event|
        current_end_date  = current[:end_time].to_date
        event_start_date  = event[:start_time].to_date
        days_between      = (event_start_date - current_end_date).to_i

        if days_between <= 1
          current[:end_time] = event[:end_time]
          current[:merged_uids] << event[:ics_uid]
          current[:description] ||= event[:description]
        else
          result << finalize_merged_event(current)
          current = event.merge(merged_uids: [ event[:ics_uid] ])
        end
      end

      result << finalize_merged_event(current)
      result
    end

    def finalize_merged_event(event)
      merged_uids = event[:merged_uids]
      event[:ics_uid] = MergedUid.for(merged_uids)
      if merged_uids.size > 1
        Rails.logger.info("Merged #{merged_uids.size} events into multi-day event: #{event[:summary]} (#{event[:start_time].to_date} - #{event[:end_time].to_date})")
      end
      event
    end

    def save_event(attrs, stats)
      event, duplicates = stored_event_for(attrs)
      attrs   = keep_stored_days(event, duplicates, attrs) if event.persisted?
      ics_uid = attrs[:ics_uid]

      if event.new_record?
        duplicate = find_duplicate_by_content(attrs)
        if duplicate
          Rails.logger.info("Skipping duplicate event: #{attrs[:summary]} (#{attrs[:ics_uid]}) - already exists as #{duplicate.ics_uid}")
          stats[:unchanged] += 1
          return
        end
      end

      was_new = event.new_record?
      @saved_events << event unless was_new

      event.assign_attributes(
        ics_uid:        ics_uid,
        summary:        attrs[:summary],
        description:    attrs[:description],
        location:       attrs[:location],
        start_time:     attrs[:start_time],
        end_time:       attrs[:end_time],
        all_day:        attrs[:all_day],
        recurrence:     attrs[:recurrence],
        category:       attrs[:category],
        organization:   attrs[:organization],
        academic_term:  attrs[:academic_term],
        event_type_raw: attrs[:event_type_raw],
        last_fetched_at: Time.current,
        source_url:     ics_url
      )

      stored_term = event.term
      event.term = if event.academic_term.present?
                     find_term_from_academic_term(event.academic_term, attrs[:start_time], attrs[:category], attrs[:summary])
      end
      event.term ||= find_term_by_date_cached(attrs[:start_time])
      event.term = stored_term if stored_term && manual?(event)

      if event.term && event.academic_term.present? && attrs[:category] == "term_dates" &&
         names_other_term?(event.academic_term, event.term)
        event.summary = fix_summary_term_reference(event.summary, event.academic_term, event.term)
      end

      content_changed = event.changed? && (event.changed - [ "last_fetched_at" ]).any?

      if was_new || content_changed || duplicates.any?
        # A row that leaves a no-class category changes the class days of
        # every user, so the old category counts as changed too.
        previous_category = event.category_in_database
        # The kept row can take the uid of a duplicate, so the duplicates go first.
        UniversityCalendarEvent.transaction do
          duplicates.each { |duplicate| remove_duplicate(duplicate, kept: event) }
          event.save!
        end
        stats[:changed_categories] << event.category if event.category.present?
        stats[:changed_categories] << previous_category if previous_category.present?
        was_new ? stats[:created] += 1 : stats[:updated] += 1
        @saved_events << event
        add_event_to_content_cache(event)
      else
        event.update_column(:last_fetched_at, Time.current) # rubocop:disable Rails/SkipsModelValidations
        stats[:unchanged] += 1
      end
    end

    # The stored row for a feed event, and the other stored rows that repeat it.
    # The feed drops each day of a break when it is past, so the uid of a run
    # (its first day) changes while the break is on. The dates find it then.
    def stored_event_for(attrs)
      uid    = attrs[:ics_uid]
      by_uid = @existing_events_by_uid[uid] ||
               @existing_events_by_uid.each_value.find { |event| first_uid(event.ics_uid) == first_uid(uid) }
      runs   = stored_runs_of(attrs)
      return [ by_uid || UniversityCalendarEvent.new(ics_uid: uid), [] ] if runs.empty? || (by_uid && runs.exclude?(by_uid))

      kept = runs.min_by { |event| [ manual?(event) ? 0 : 1, event.start_time, event.id ] }
      [ kept, runs.reject { |event| event == kept || manual?(event) } ]
    end

    # The stored all-day rows with the same title, category and term that
    # overlap the feed event or are next to it, the rule that
    # merge_consecutive_events uses. A row of a day in this run always counts,
    # and a row of another event in this feed never does. A row added by hand
    # can have any term.
    def stored_runs_of(attrs)
      return [] unless attrs[:all_day]

      own_uids = attrs[:merged_uids] || [ attrs[:ics_uid] ]

      @existing_events_by_uid.values.select do |event|
        next false unless event.all_day && touches?(event, attrs) && @saved_events.exclude?(event)

        uid = first_uid(event.ics_uid)
        own_uids.include?(uid) || (@feed_uids.exclude?(uid) && same_run?(event, attrs))
      end
    end

    # True when the days overlap or are next to each other.
    def touches?(event, attrs)
      event.start_time.to_date <= attrs[:end_time].to_date + 1 && event.end_time.to_date >= attrs[:start_time].to_date - 1
    end

    def same_run?(event, attrs)
      event.category == attrs[:category] &&
        (manual?(event) || event.academic_term == attrs[:academic_term]) &&
        normalize_title(event.summary) == normalize_title(attrs[:summary])
    end

    def normalize_title(title) = title.to_s.squish.downcase

    def first_uid(uid) = MergedUid.root(uid) || uid

    def manual?(event) = event.ics_uid.start_with?(Recategorize::MANUAL_UID_PREFIX)

    # The feed attributes, with the stored days that the feed cannot list: the
    # days outside listed_days, of the kept row and its duplicates. A row added
    # by hand also keeps its own text and days, so the feed can only add days
    # to it. A row that keeps its start keeps its uid too, so the next import
    # finds it. A stored row on other days has moved, and takes the feed days.
    def keep_stored_days(event, duplicates, attrs)
      return attrs unless attrs[:all_day] && event.all_day && touches?(event, attrs)

      rows   = [ event, *duplicates ]
      starts = rows.select { |row| manual?(row) || lost_first_days?(row, attrs) }.map(&:start_time)
      ends   = rows.select { |row| manual?(row) || (listed_days.end && row.end_time.to_date > listed_days.end) }.map(&:end_time)
      start  = [ attrs[:start_time], *starts ].min
      kept   = { start_time: start, end_time: [ attrs[:end_time], *ends ].max }

      if manual?(event)
        kept.merge!(event.attributes.symbolize_keys.slice(:ics_uid, :summary, :description, :location, :organization,
                                                          :academic_term, :event_type_raw, :recurrence))
      elsif start < attrs[:start_time]
        kept.merge!(ics_uid: event.ics_uid, description: event.description.presence || attrs[:description])
      end
      attrs.merge(kept)
    end

    # When the first day has the same uid, the feed still lists it, and the
    # start in the feed is right.
    def lost_first_days?(row, attrs)
      row.start_time.to_date < listed_days.begin && first_uid(row.ics_uid) != first_uid(attrs[:ics_uid])
    end

    # The days that this feed can list: it drops past days, and a backfill
    # (backfill_url) has only the days in its range.
    def listed_days
      @listed_days ||= begin
        range = URI.decode_www_form(URI(ics_url).query.to_s).to_h
        first = [ Time.zone.today, range["startdt"]&.to_date ].compact.max
        first..range["enddt"]&.to_date
      end
    end

    def remove_duplicate(duplicate, kept:)
      Rails.logger.info("Removing event #{duplicate.ics_uid}: it repeats #{kept.ics_uid}")
      duplicate.destroy!
      @existing_events_by_uid.delete_if { |_uid, event| event == duplicate }
      @existing_events_by_content.each_value { |events| events.delete(duplicate) }
    end

    # The import loads every stored event first (preload_existing_events), so
    # the lookups read memory, not the table.
    def find_duplicate_by_content(attrs)
      content_key = [ attrs[:summary], attrs[:start_time], attrs[:end_time], attrs[:category] ]
      exact = (@existing_events_by_content[content_key] || []).find { |e| e.ics_uid != attrs[:ics_uid] }
      return exact if exact

      fuzzy_matches = find_fuzzy_duplicates_in_memory(attrs)
      return nil if fuzzy_matches.empty?

      DuplicateMatcher.preferred_event(fuzzy_matches)
    end

    def add_event_to_content_cache(event)
      content_key = [ event.summary, event.start_time, event.end_time, event.category ]
      @existing_events_by_content[content_key] ||= []
      @existing_events_by_content[content_key] << event
      @existing_events_by_uid.delete_if { |_uid, stored| stored == event }
      @existing_events_by_uid[event.ics_uid] = event
    end

    def find_fuzzy_duplicates_in_memory(attrs)
      start_date      = attrs[:start_time].to_date
      end_date        = attrs[:end_time].to_date
      start_day_begin = start_date.beginning_of_day
      start_day_end   = start_date.end_of_day + 1.second
      end_day_begin   = end_date.beginning_of_day
      end_day_end     = end_date.end_of_day + 1.second

      all_events = @existing_events_by_content.values.flatten
      candidates = all_events.select do |e|
        e.category  == attrs[:category] &&
          e.ics_uid != attrs[:ics_uid] &&
          e.start_time >= start_day_begin && e.start_time < start_day_end &&
          e.end_time   >= end_day_begin   && e.end_time   < end_day_end
      end

      candidates.select { |event| DuplicateMatcher.similar?(attrs[:summary], event.summary) }
    end

    def extract_custom_fields(ics_event)
      fields = {}

      ics_event.custom_properties.each do |key, values|
        next unless key.to_s.start_with?("x_trumba_customfield")

        values.each do |value|
          next unless value.respond_to?(:ical_params) && value.ical_params["name"].present?

          field_name  = value.ical_params["name"].first
          field_value = value.to_s.strip
          fields[field_name] = field_value
        end
      end

      fields
    end

    def parse_ics_time(ics_time)
      return nil unless ics_time

      if date_value?(ics_time)
        date = ics_time.respond_to?(:value) ? ics_time.value : ics_time
        Time.zone.local(date.year, date.month, date.day, 0, 0, 0)
      elsif ics_time.respond_to?(:to_time)
        ics_time.to_time.in_time_zone(Time.zone)
      else
        Time.zone.parse(ics_time.to_s)
      end
    end

    # A DATE value, not a DATE-TIME (RFC 5545).
    def date_value?(ics_time)
      ics_time.is_a?(Icalendar::Values::Date) ||
        (ics_time.respond_to?(:value) && ics_time.value.is_a?(Date) && !ics_time.value.is_a?(DateTime))
    end

    def all_day_event?(ics_event)
      return true if date_value?(ics_event.dtstart)

      all_day_prop = ics_event.custom_properties["x_microsoft_cdo_alldayevent"]
      return true if all_day_prop&.first&.to_s&.upcase == "TRUE"

      start_time = parse_ics_time(ics_event.dtstart)
      end_time   = parse_ics_time(ics_event.dtend)
      pseudo_all_day_times?(start_time, end_time)
    end

    def pseudo_all_day_times?(start_time, end_time)
      return false unless start_time && end_time

      start_is_noon   = start_time.hour == 12 && start_time.min <= 1
      end_is_midnight = end_time.hour == 23 && end_time.min >= 58

      start_is_noon && end_is_midnight
    end

    def extract_recurrence(ics_event)
      return nil if ics_event.rrule.blank?

      # A Recur value is an OpenStruct, so to_s would store its inspect text.
      ics_event.rrule.map { |rule| "RRULE:#{rule.value_ical}" }
    end

    def clean_description(description)
      return nil if description.blank?

      result = description
               .gsub(/<br\s*\/?>/, "\n")
               .gsub(/<[^>]+>/, "")

      decode_html_entities(result)&.strip&.presence
    end

    def decode_html_entities(text)
      return nil if text.blank?

      html_entities_decoder.decode(text.to_s)
    end

    def html_entities_decoder
      @html_entities_decoder ||= HTMLEntities.new
    end

    def find_term_from_academic_term(academic_term_str, event_date, category = nil, summary = nil)
      if category == "term_dates"
        return infer_term_from_date_for_boundary_event(academic_term_str, event_date, summary)
      end

      season = TermCode.season_in(academic_term_str)
      return nil unless season

      # A year in the term name wins. Without one, guess it from the event date.
      named_year = academic_term_str.to_s[/\b(20\d{2})\b/, 1]
      year = named_year&.to_i || event_date.year
      year -= 1 if named_year.nil? && season == "fall" && event_date.month < 6

      @term_cache[TermCode.for(year, season)]
    end

    def find_term_by_date_cached(date)
      date_key = date.to_date
      @term_by_date_cache[date_key] ||= @terms_with_dates.find { |t| date_key.between?(t.start_date, t.end_date) }
    end

    def infer_term_from_date_for_boundary_event(academic_term_str, event_date, summary)
      inferred = TermCode.for_date(event_date)
      claimed_season = TermCode.season_in(academic_term_str)

      if claimed_season && claimed_season != TermCode.season(inferred)
        Rails.logger.warn(
          "Term mismatch detected for '#{summary}': " \
          "ICS claims '#{academic_term_str}' but date #{event_date.to_date} suggests #{TermCode.label(inferred)}. " \
          "Using date-based inference."
        )
      end

      @term_cache[inferred]
    end

    # The ICS term name and the term of the event date differ: a name with a
    # year must name the same term, and a name without one the same season.
    def names_other_term?(academic_term, term)
      named = TermCode.read(academic_term)
      return named != term.uid if named

      season = TermCode.season_in(academic_term)
      season.present? && season != term.season
    end

    def fix_summary_term_reference(summary, incorrect_term, correct_term)
      named_year = incorrect_term[/\d{4}/]

      corrected = summary.gsub(/for\s+#{TermCode::LABEL_TEXT}/i) { "for #{correct_term.name}" }
      if named_year
        corrected = corrected.gsub(TermCode::LABEL_TEXT) { |label| Regexp.last_match(2) == named_year ? correct_term.name : label }
      end

      Rails.logger.info("Corrected summary: '#{summary}' -> '#{corrected}'") if corrected != summary

      corrected
    end
  end
end
